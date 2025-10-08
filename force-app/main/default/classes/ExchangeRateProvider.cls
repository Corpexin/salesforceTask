/**
 * @description ExchangeRateProvider class for fetching and processing exchange rates from Czech National Bank
 * @author CNB Exchange Rates Team
 * @version 1.0
 * @since 2024
 */
public with sharing class ExchangeRateProvider {
    
    // Constants
    private static final String CNB_BASE_URL = 'https://www.cnb.cz';
    private static final String CNB_ENDPOINT = '/cs/financni_trhy/devizovy_trh/kurzy_devizoveho_trhu/denni_kurz.xml';
    private static final String CNB_ENGLISH_ENDPOINT = '/en/financial-markets/foreign-exchange-market/central-bank-exchange-rate-fixing/denni_kurz.xml';
    private static final String DATA_SOURCE = 'CNB';
    private static final Integer TIMEOUT_MS = 30000; // 30 seconds
    
    // Error messages
    private static final String ERROR_HTTP_REQUEST = 'HTTP request failed';
    private static final String ERROR_XML_PARSING = 'XML parsing failed';
    private static final String ERROR_DATABASE_OPERATION = 'Database operation failed';
    private static final String ERROR_INVALID_RESPONSE = 'Invalid response from CNB';
    
    /**
     * @description Main method to fetch and process exchange rates from CNB
     * @return ExchangeRateResult containing success status and details
     */
    public static ExchangeRateResult fetchAndProcessExchangeRates() {
        ExchangeRateResult result = new ExchangeRateResult();
        
        try {
            // Fetch exchange rates from CNB
            String xmlResponse = fetchExchangeRatesFromCNB();
            
            if (String.isBlank(xmlResponse)) {
                result.addError('No data received from CNB');
                return result;
            }
            
            // Parse XML response
            CNBExchangeRateData cnbData = parseCNBXMLResponse(xmlResponse);
            
            if (cnbData == null || cnbData.rates.isEmpty()) {
                result.addError('No exchange rates found in CNB response');
                return result;
            }
            
            // Process and store exchange rates
            ProcessResult processResult = processExchangeRates(cnbData);
            
            result.success = processResult.success;
            result.processedCount = processResult.processedCount;
            result.errorCount = processResult.errorCount;
            result.errors.addAll(processResult.errors);
            result.message = String.format('Processed {0} exchange rates successfully',
            new List<Object>{processResult.processedCount});
            
        } catch (Exception e) {
            result.success = false;
            result.addError('Unexpected error: ' + e.getMessage());
            System.debug(LoggingLevel.ERROR, 'ExchangeRateProvider.fetchAndProcessExchangeRates: ' + e.getMessage());
            System.debug(LoggingLevel.ERROR, 'Stack trace: ' + e.getStackTraceString());
        }
        
        return result;
    }
    
    /**
     * @description Fetches exchange rates from Czech National Bank
     * @return XML response string
     */
    private static String fetchExchangeRatesFromCNB() {
        Http http = new Http();
        HttpRequest request = new HttpRequest();
        
        // Try Czech endpoint first, fallback to English
        String endpoint = CNB_BASE_URL + CNB_ENDPOINT;
        request.setEndpoint(endpoint);
        request.setMethod('GET');
        request.setTimeout(TIMEOUT_MS);
        request.setHeader('Accept', 'application/xml, text/xml, */*');
        request.setHeader('User-Agent', 'Salesforce-CNB-ExchangeRates/1.0');
        
        try {
            HttpResponse response = http.send(request);
            
            if (response.getStatusCode() == 200) {
                return response.getBody();
            } else if (response.getStatusCode() == 404) {
                // Try English endpoint as fallback
                request.setEndpoint(CNB_BASE_URL + CNB_ENGLISH_ENDPOINT);
                response = http.send(request);
                
                if (response.getStatusCode() == 200) {
                    return response.getBody();
                }
            }
            
            throw new ExchangeRateException(ERROR_HTTP_REQUEST + ': ' + response.getStatusCode() + ' ' + response.getStatus());
            
        } catch (Exception e) {
            throw new ExchangeRateException(ERROR_HTTP_REQUEST + ': ' + e.getMessage());
        }
    }
    
    /**
     * @description Parses CNB XML response into structured data
     * @param xmlResponse XML response from CNB
     * @return CNBExchangeRateData object
     */
    private static CNBExchangeRateData parseCNBXMLResponse(String xmlResponse) {
        try {
            CNBExchangeRateData cnbData = new CNBExchangeRateData();
            Dom.Document doc = new Dom.Document();
            doc.load(xmlResponse);
            
            Dom.XmlNode root = doc.getRootElement();
            
            // Get date from root element
            String dateStr = root.getAttribute('datum', null);
            if (String.isNotBlank(dateStr)) {
                cnbData.rateDate = Date.valueOf(dateStr);
            } else {
                cnbData.rateDate = Date.today();
            }
            
            // Get sequence number
            String seqStr = root.getAttribute('poradi', null);
            if (String.isNotBlank(seqStr)) {
                cnbData.sequenceNumber = Integer.valueOf(seqStr);
            }
            
            // Parse exchange rates
            List<Dom.XmlNode> rateNodes = root.getChildElements();
            for (Dom.XmlNode rateNode : rateNodes) {
                if (rateNode.getName() == 'radek') {
                    CNBExchangeRate rate = parseExchangeRateNode(rateNode);
                    if (rate != null) {
                        cnbData.rates.add(rate);
                    }
                }
            }
            
            return cnbData;
            
        } catch (Exception e) {
            throw new ExchangeRateException(ERROR_XML_PARSING + ': ' + e.getMessage());
        }
    }
    
    /**
     * @description Parses individual exchange rate node
     * @param rateNode XML node containing exchange rate data
     * @return CNBExchangeRate object
     */
    private static CNBExchangeRate parseExchangeRateNode(Dom.XmlNode rateNode) {
        try {
            CNBExchangeRate rate = new CNBExchangeRate();
            
            rate.country = rateNode.getAttribute('zeme', '');
            rate.currencyName = rateNode.getAttribute('mena', '');
            rate.amount = Integer.valueOf(rateNode.getAttribute('mnozstvi', '1'));
            rate.currencyCode = rateNode.getAttribute('kod', '');
            rate.exchangeRate = Decimal.valueOf(rateNode.getAttribute('kurz', '0'));
            
            // Validate required fields
            if (String.isBlank(rate.currencyCode) || rate.exchangeRate == 0) {
                return null;
            }
            
            return rate;
            
        } catch (Exception e) {
            System.debug(LoggingLevel.WARN, 'Failed to parse exchange rate node: ' + e.getMessage());
            return null;
        }
    }
    
    /**
     * @description Processes exchange rates and stores them in Salesforce
     * @param cnbData Parsed CNB data
     * @return ProcessResult containing processing statistics
     */
    private static ProcessResult processExchangeRates(CNBExchangeRateData cnbData) {
        ProcessResult result = new ProcessResult();
        
        try {
            // Get or create currencies
            Map<String, Id> currencyMap = getOrCreateCurrencies(cnbData.rates);
            
            // Prepare exchange rate records
            List<Exchange_Rate__c> exchangeRates = new List<Exchange_Rate__c>();
            List<Exchange_Rate__c> existingRates = getExistingRates(cnbData.rateDate);
            Map<String, Exchange_Rate__c> existingRateMap = new Map<String, Exchange_Rate__c>();
            
            for (Exchange_Rate__c existingRate : existingRates) {
                existingRateMap.put(existingRate.Currency_Code__c, existingRate);
            }
            
            // Mark all existing rates as not latest
            List<Exchange_Rate__c> ratesToUpdate = new List<Exchange_Rate__c>();
            for (Exchange_Rate__c existingRate : existingRates) {
                if (existingRate.Is_Latest__c) {
                    existingRate.Is_Latest__c = false;
                    ratesToUpdate.add(existingRate);
                }
            }
            
            if (!ratesToUpdate.isEmpty()) {
                update ratesToUpdate;
            }
            
            // Create new exchange rate records
            for (CNBExchangeRate cnbRate : cnbData.rates) {
                if (currencyMap.containsKey(cnbRate.currencyCode)) {
                    Exchange_Rate__c exchangeRate = new Exchange_Rate__c();
                    exchangeRate.Currency__c = currencyMap.get(cnbRate.currencyCode);
                    exchangeRate.Rate_Date__c = cnbData.rateDate;
                    exchangeRate.Exchange_Rate__c = cnbRate.exchangeRate;
                    exchangeRate.Amount__c = cnbRate.amount;
                    exchangeRate.Currency_Code__c = cnbRate.currencyCode;
                    exchangeRate.Data_Source__c = DATA_SOURCE;
                    exchangeRate.Last_Updated__c = DateTime.now();
                    exchangeRate.Is_Latest__c = true;
                    
                    exchangeRates.add(exchangeRate);
                }
            }
            
            // Insert new exchange rates
            if (!exchangeRates.isEmpty()) {
                insert exchangeRates;
                result.processedCount = exchangeRates.size();
            }
            
            result.success = true;
            
        } catch (Exception e) {
            result.success = false;
            result.addError(ERROR_DATABASE_OPERATION + ': ' + e.getMessage());
            System.debug(LoggingLevel.ERROR, 'ProcessExchangeRates error: ' + e.getMessage());
        }
        
        return result;
    }
    
    /**
     * @description Gets or creates currency records
     * @param rates List of exchange rates
     * @return Map of currency code to currency record ID
     */
    private static Map<String, Id> getOrCreateCurrencies(List<CNBExchangeRate> rates) {
        Map<String, Id> currencyMap = new Map<String, Id>();
        Set<String> currencyCodes = new Set<String>();
        
        for (CNBExchangeRate rate : rates) {
            currencyCodes.add(rate.currencyCode);
        }
        
        // Query existing currencies
        List<Currency__c> existingCurrencies = [
            SELECT Id, Currency_Code__c, Currency_Name__c, Country__c
            FROM Currency__c
            WHERE Currency_Code__c IN :currencyCodes
        ];
        
        for (Currency__c currency : existingCurrencies) {
            currencyMap.put(currency.Currency_Code__c, currency.Id);
        }
        
        // Create missing currencies
        List<Currency__c> currenciesToCreate = new List<Currency__c>();
        for (CNBExchangeRate rate : rates) {
            if (!currencyMap.containsKey(rate.currencyCode)) {
                Currency__c currency = new Currency__c();
                currency.Currency_Code__c = rate.currencyCode;
                currency.Currency_Name__c = rate.currencyName;
                currency.Country__c = rate.country;
                currency.Is_Active__c = true;
                currenciesToCreate.add(currency);
            }
        }
        
        if (!currenciesToCreate.isEmpty()) {
            insert currenciesToCreate;
            for (Currency__c currency : currenciesToCreate) {
                currencyMap.put(currency.Currency_Code__c, currency.Id);
            }
        }
        
        return currencyMap;
    }
    
    /**
     * @description Gets existing exchange rates for a specific date
     * @param rateDate Date to query
     * @return List of existing exchange rates
     */
    private static List<Exchange_Rate__c> getExistingRates(Date rateDate) {
        return [
            SELECT Id, Currency_Code__c, Is_Latest__c
            FROM Exchange_Rate__c
            WHERE Rate_Date__c = :rateDate
        ];
    }
    
    /**
     * @description Gets the latest exchange rates for display
     * @return List of latest exchange rates
     */
    public static List<Exchange_Rate__c> getLatestExchangeRates() {
        return [
            SELECT Id, Currency_Code__c, Exchange_Rate__c, Amount__c, Rate_Date__c, Last_Updated__c,
                   Currency__r.Currency_Name__c, Currency__r.Currency_Symbol__c, Currency__r.Country__c
            FROM Exchange_Rate__c
            WHERE Is_Latest__c = true
            ORDER BY Currency_Code__c
        ];
    }
    
    /**
     * @description Gets exchange rates for a specific date
     * @param rateDate Date to query
     * @return List of exchange rates for the date
     */
    public static List<Exchange_Rate__c> getExchangeRatesForDate(Date rateDate) {
        return [
            SELECT Id, Currency_Code__c, Exchange_Rate__c, Amount__c, Rate_Date__c, Last_Updated__c,
                   Currency__r.Currency_Name__c, Currency__r.Currency_Symbol__c, Currency__r.Country__c
            FROM Exchange_Rate__c
            WHERE Rate_Date__c = :rateDate
            ORDER BY Currency_Code__c
        ];
    }
    
    // Inner classes for data structures
    
    /**
     * @description Result class for exchange rate operations
     */
    public class ExchangeRateResult {
        public Boolean success { get; set; }
        public String message { get; set; }
        public Integer processedCount { get; set; }
        public Integer errorCount { get; set; }
        public List<String> errors { get; set; }
        
        public ExchangeRateResult() {
            this.success = false;
            this.processedCount = 0;
            this.errorCount = 0;
            this.errors = new List<String>();
        }
        
        public void addError(String error) {
            this.errors.add(error);
            this.errorCount++;
        }
    }
    
    /**
     * @description Process result class
     */
    private class ProcessResult {
        public Boolean success { get; set; }
        public Integer processedCount { get; set; }
        public Integer errorCount { get; set; }
        public List<String> errors { get; set; }
        
        public ProcessResult() {
            this.success = false;
            this.processedCount = 0;
            this.errorCount = 0;
            this.errors = new List<String>();
        }
        
        public void addError(String error) {
            this.errors.add(error);
            this.errorCount++;
        }
    }
    
    /**
     * @description CNB exchange rate data container
     */
    private class CNBExchangeRateData {
        public Date rateDate { get; set; }
        public Integer sequenceNumber { get; set; }
        public List<CNBExchangeRate> rates { get; set; }
        
        public CNBExchangeRateData() {
            this.rates = new List<CNBExchangeRate>();
        }
    }
    
    /**
     * @description CNB exchange rate structure
     */
    private class CNBExchangeRate {
        public String country { get; set; }
        public String currencyName { get; set; }
        public Integer amount { get; set; }
        public String currencyCode { get; set; }
        public Decimal exchangeRate { get; set; }
    }
    
    /**
     * @description Custom exception for exchange rate operations
     */
    public class ExchangeRateException extends Exception {}
}