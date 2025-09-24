/**
 * @description Controller for ExchangeRates Visualforce page
 * @author CNB Exchange Rates Team
 * @version 1.0
 * @since 2024
 */
public with sharing class ExchangeRatesController {
    
    // Properties
    public List<Exchange_Rate__c> exchangeRates { get; set; }
    public Date selectedDate { get; set; }
    public String currencyFilter { get; set; }
    public String statusMessage { get; set; }
    public Boolean isLoading { get; set; }
    public Boolean showSchedulerInfo { get; set; }
    public List<ExchangeRateScheduler.ScheduledJobInfo> scheduledJobs { get; set; }
    public String lastUpdateTime { get; set; }
    
    // Constants
    private static final String STATUS_SUCCESS = 'success';
    private static final String STATUS_ERROR = 'error';
    private static final String STATUS_WARNING = 'warning';
    
    /**
     * @description Constructor
     */
    public ExchangeRatesController() {
        initializeProperties();
        loadExchangeRates();
        loadSchedulerInfo();
    }
    
    /**
     * @description Initializes controller properties
     */
    private void initializeProperties() {
        this.exchangeRates = new List<Exchange_Rate__c>();
        this.selectedDate = Date.today();
        this.currencyFilter = '';
        this.statusMessage = 'Loading exchange rates...';
        this.isLoading = false;
        this.showSchedulerInfo = true;
        this.scheduledJobs = new List<ExchangeRateScheduler.ScheduledJobInfo>();
        this.lastUpdateTime = '';
    }
    
    /**
     * @description Loads exchange rates based on current filters
     */
    public void loadExchangeRates() {
        try {
            this.isLoading = true;
            this.statusMessage = 'Loading exchange rates...';
            
            if (this.selectedDate != null) {
                this.exchangeRates = ExchangeRateProvider.getExchangeRatesForDate(this.selectedDate);
            } else {
                this.exchangeRates = ExchangeRateProvider.getLatestExchangeRates();
            }
            
            // Apply currency filter if specified
            if (String.isNotBlank(this.currencyFilter)) {
                String filter = this.currencyFilter.toUpperCase();
                List<Exchange_Rate__c> filteredRates = new List<Exchange_Rate__c>();
                
                for (Exchange_Rate__c rate : this.exchangeRates) {
                    if (rate.Currency_Code__c != null && rate.Currency_Code__c.contains(filter)) {
                        filteredRates.add(rate);
                    }
                }
                
                this.exchangeRates = filteredRates;
            }
            
            // Set status message
            if (this.exchangeRates.isEmpty()) {
                this.statusMessage = 'No exchange rates found for the selected criteria.';
                setStatusMessage(STATUS_WARNING);
            } else {
                this.statusMessage = String.format('Found {0} exchange rates',
                new List<Object>{this.exchangeRates.size()});
                setStatusMessage(STATUS_SUCCESS);
            }
            
            // Set last update time
            if (!this.exchangeRates.isEmpty()) {
                DateTime latestUpdate = this.exchangeRates[0].Last_Updated__c;
                for (Exchange_Rate__c rate : this.exchangeRates) {
                    if (rate.Last_Updated__c != null &&
                    (latestUpdate == null || rate.Last_Updated__c > latestUpdate)) {
                        latestUpdate = rate.Last_Updated__c;
                    }
                }
                
                if (latestUpdate != null) {
                    this.lastUpdateTime = latestUpdate.format('yyyy-MM-dd HH:mm:ss');
                }
            }
            
        } catch (Exception e) {
            this.statusMessage = 'Error loading exchange rates: ' + e.getMessage();
            setStatusMessage(STATUS_ERROR);
            System.debug(LoggingLevel.ERROR, 'Error in loadExchangeRates: ' + e.getMessage());
            System.debug(LoggingLevel.ERROR, 'Stack trace: ' + e.getStackTraceString());
        } finally {
            this.isLoading = false;
        }
    }
    
    /**
     * @description Refreshes exchange rates
     */
    public void refreshRates() {
        loadExchangeRates();
    }
    
    /**
     * @description Updates exchange rates from CNB
     */
    public void updateFromCNB() {
        try {
            this.isLoading = true;
            this.statusMessage = 'Updating exchange rates from CNB...';
            
            // Call the exchange rate provider
            ExchangeRateProvider.ExchangeRateResult result = ExchangeRateProvider.fetchAndProcessExchangeRates();
            
            if (result.success) {
                this.statusMessage = String.format('Successfully updated {0} exchange rates from CNB',
                new List<Object>{result.processedCount});
                setStatusMessage(STATUS_SUCCESS);
                
                // Reload the rates
                loadExchangeRates();
            } else {
                this.statusMessage = 'Failed to update exchange rates: ' + result.message;
                setStatusMessage(STATUS_ERROR);
                
                // Add detailed error information
                if (!result.errors.isEmpty()) {
                    this.statusMessage += '\nErrors: ' + String.join(result.errors, '; ');
                }
            }
            
        } catch (Exception e) {
            this.statusMessage = 'Error updating exchange rates: ' + e.getMessage();
            setStatusMessage(STATUS_ERROR);
            System.debug(LoggingLevel.ERROR, 'Error in updateFromCNB: ' + e.getMessage());
            System.debug(LoggingLevel.ERROR, 'Stack trace: ' + e.getStackTraceString());
        } finally {
            this.isLoading = false;
        }
    }
    
    /**
     * @description Resets filters to default values
     */
    public void resetFilters() {
        this.selectedDate = Date.today();
        this.currencyFilter = '';
        loadExchangeRates();
    }
    
    /**
     * @description Loads scheduler information
     */
    public void loadSchedulerInfo() {
        try {
            this.scheduledJobs = ExchangeRateScheduler.getScheduledJobInfo();
        } catch (Exception e) {
            System.debug(LoggingLevel.ERROR, 'Error loading scheduler info: ' + e.getMessage());
        }
    }
    
    /**
     * @description Schedules daily exchange rate updates
     */
    public void scheduleDailyUpdate() {
        try {
            String jobId = ExchangeRateScheduler.scheduleDailyUpdate();
            this.statusMessage = 'Daily exchange rate update scheduled successfully. Job ID: ' + jobId;
            setStatusMessage(STATUS_SUCCESS);
            
            // Reload scheduler info
            loadSchedulerInfo();
            
        } catch (Exception e) {
            this.statusMessage = 'Error scheduling daily update: ' + e.getMessage();
            setStatusMessage(STATUS_ERROR);
            System.debug(LoggingLevel.ERROR, 'Error in scheduleDailyUpdate: ' + e.getMessage());
        }
    }
    
    /**
     * @description Schedules weekday exchange rate updates
     */
    public void scheduleWeekdayUpdate() {
        try {
            String jobId = ExchangeRateScheduler.scheduleWeekdayUpdate();
            this.statusMessage = 'Weekday exchange rate update scheduled successfully. Job ID: ' + jobId;
            setStatusMessage(STATUS_SUCCESS);
            
            // Reload scheduler info
            loadSchedulerInfo();
            
        } catch (Exception e) {
            this.statusMessage = 'Error scheduling weekday update: ' + e.getMessage();
            setStatusMessage(STATUS_ERROR);
            System.debug(LoggingLevel.ERROR, 'Error in scheduleWeekdayUpdate: ' + e.getMessage());
        }
    }
    
    /**
     * @description Gets exchange rates for a specific currency
     * @param currencyCode Currency code to filter by
     * @return List of exchange rates for the currency
     */
    public List<Exchange_Rate__c> getExchangeRatesForCurrency(String currencyCode) {
        if (String.isBlank(currencyCode)) {
            return new List<Exchange_Rate__c>();
        }
        
        try {
            return [
                SELECT Id, Currency_Code__c, Exchange_Rate__c, Amount__c, Rate_Date__c, Last_Updated__c,
                       Currency__r.Currency_Name__c, Currency__r.Currency_Symbol__c, Currency__r.Country__c
                FROM Exchange_Rate__c
                WHERE Currency_Code__c = :currencyCode.toUpperCase()
                AND Is_Latest__c = true
                ORDER BY Rate_Date__c DESC
            ];
        } catch (Exception e) {
            System.debug(LoggingLevel.ERROR, 'Error getting exchange rates for currency: ' + e.getMessage());
            return new List<Exchange_Rate__c>();
        }
    }
    
    /**
     * @description Gets available currency codes
     * @return List of available currency codes
     */
    public List<String> getAvailableCurrencyCodes() {
        Set<String> currencyCodes = new Set<String>();
        
        for (Exchange_Rate__c rate : this.exchangeRates) {
            if (String.isNotBlank(rate.Currency_Code__c)) {
                currencyCodes.add(rate.Currency_Code__c);
            }
        }
        
        List<String> sortedCodes = new List<String>(currencyCodes);
        sortedCodes.sort();
        return sortedCodes;
    }
    
    /**
     * @description Gets exchange rate statistics
     * @return Map of statistics
     */
    public Map<String, Object> getExchangeRateStatistics() {
        Map<String, Object> stats = new Map<String, Object>();
        
        if (this.exchangeRates.isEmpty()) {
            stats.put('totalRates', 0);
            stats.put('totalCurrencies', 0);
            stats.put('latestDate', null);
            stats.put('oldestDate', null);
            return stats;
        }
        
        stats.put('totalRates', this.exchangeRates.size());
        
        Set<String> currencies = new Set<String>();
        Date latestDate = null;
        Date oldestDate = null;
        
        for (Exchange_Rate__c rate : this.exchangeRates) {
            if (String.isNotBlank(rate.Currency_Code__c)) {
                currencies.add(rate.Currency_Code__c);
            }
            
            if (rate.Rate_Date__c != null) {
                if (latestDate == null || rate.Rate_Date__c > latestDate) {
                    latestDate = rate.Rate_Date__c;
                }
                if (oldestDate == null || rate.Rate_Date__c < oldestDate) {
                    oldestDate = rate.Rate_Date__c;
                }
            }
        }
        
        stats.put('totalCurrencies', currencies.size());
        stats.put('latestDate', latestDate);
        stats.put('oldestDate', oldestDate);
        
        return stats;
    }
    
    /**
     * @description Sets status message with appropriate styling
     * @param statusType Type of status (success, error, warning)
     */
    private void setStatusMessage(String statusType) {
        // This method can be extended to add CSS classes or other styling
        // For now, it just sets the message
    }
    
    /**
     * @description Gets page title based on current state
     * @return Page title
     */
    public String getPageTitle() {
        if (this.selectedDate != null) {
            return 'CNB Exchange Rates - ' + this.selectedDate.format();
        } else {
            return 'CNB Exchange Rates - Latest';
        }
    }
    
    /**
     * @description Checks if there are any exchange rates loaded
     * @return Boolean indicating if rates are loaded
     */
    public Boolean getHasRates() {
        return this.exchangeRates != null && !this.exchangeRates.isEmpty();
    }
    
    /**
     * @description Gets the count of loaded exchange rates
     * @return Number of exchange rates
     */
    public Integer getRateCount() {
        return this.exchangeRates != null ? this.exchangeRates.size() : 0;
    }
}