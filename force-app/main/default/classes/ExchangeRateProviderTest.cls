/**
 * @description Test class for ExchangeRateProvider
 * @author CNB Exchange Rates Team
 * @version 1.0
 * @since 2024
 */
@IsTest
private class ExchangeRateProviderTest {
    
    // Test data constants
    private static final String TEST_CURRENCY_CODE = 'USD';
    private static final String TEST_CURRENCY_NAME = 'US Dollar';
    private static final String TEST_COUNTRY = 'United States';
    private static final Decimal TEST_EXCHANGE_RATE = 23.456;
    private static final Integer TEST_AMOUNT = 1;
    private static final Date TEST_RATE_DATE = Date.today();
    
    /**
     * @description Test data setup
     */
    @TestSetup
    static void setupTestData() {
        // Create test currency
        Currency__c testCurrency = new Currency__c(
            Currency_Code__c = TEST_CURRENCY_CODE,
        Currency_Name__c = TEST_CURRENCY_NAME,
        Country__c = TEST_COUNTRY,
        Is_Active__c = true
            );
        insert testCurrency;
        
        // Create test exchange rate
        Exchange_Rate__c testRate = new Exchange_Rate__c(
            Currency__c = testCurrency.Id,
        Rate_Date__c = TEST_RATE_DATE,
        Exchange_Rate__c = TEST_EXCHANGE_RATE,
        Amount__c = TEST_AMOUNT,
        Currency_Code__c = TEST_CURRENCY_CODE,
        Data_Source__c = 'CNB',
        Last_Updated__c = DateTime.now(),
        Is_Latest__c = true
            );
        insert testRate;
    }
    
    /**
     * @description Test successful exchange rate fetching and processing
     */
    @IsTest
    static void testFetchAndProcessExchangeRates_Success() {
        // Mock HTTP response
        String mockXMLResponse = createMockCNBXMLResponse();
        
        Test.setMock(HttpCalloutMock.class, new MockCNBHttpResponse(mockXMLResponse, 200));
        
        Test.startTest();
        ExchangeRateProvider.ExchangeRateResult result = ExchangeRateProvider.fetchAndProcessExchangeRates();
        Test.stopTest();
        
        // Assertions
        System.assertNotEquals(null, result, 'Result should not be null');
        System.assertEquals(true, result.success, 'Result should be successful');
        System.assert(result.processedCount > 0, 'Should have processed some exchange rates');
        System.assertEquals(0, result.errorCount, 'Should have no errors');
        System.assert(result.errors.isEmpty(), 'Should have no error messages');
        
        // Verify data was inserted
        List<Exchange_Rate__c> rates = [SELECT Id, Currency_Code__c, Exchange_Rate__c FROM Exchange_Rate__c];
        System.assert(rates.size() > 0, 'Should have exchange rates in database');
    }
    
    /**
     * @description Test HTTP request failure
     */
    @IsTest
    static void testFetchAndProcessExchangeRates_HttpError() {
        Test.setMock(HttpCalloutMock.class, new MockCNBHttpResponse('', 500));
        
        Test.startTest();
        ExchangeRateProvider.ExchangeRateResult result = ExchangeRateProvider.fetchAndProcessExchangeRates();
        Test.stopTest();
        
        // Assertions
        System.assertNotEquals(null, result, 'Result should not be null');
        System.assertEquals(false, result.success, 'Result should not be successful');
        System.assert(result.errors.size() > 0, 'Should have error messages');
    }
    
    /**
     * @description Test invalid XML response
     */
    @IsTest
    static void testFetchAndProcessExchangeRates_InvalidXML() {
        Test.setMock(HttpCalloutMock.class, new MockCNBHttpResponse('Invalid XML', 200));
        
        Test.startTest();
        ExchangeRateProvider.ExchangeRateResult result = ExchangeRateProvider.fetchAndProcessExchangeRates();
        Test.stopTest();
        
        // Assertions
        System.assertNotEquals(null, result, 'Result should not be null');
        System.assertEquals(false, result.success, 'Result should not be successful');
        System.assert(result.errors.size() > 0, 'Should have error messages');
    }
    
    /**
     * @description Test empty XML response
     */
    @IsTest
    static void testFetchAndProcessExchangeRates_EmptyResponse() {
        Test.setMock(HttpCalloutMock.class, new MockCNBHttpResponse('', 200));
        
        Test.startTest();
        ExchangeRateProvider.ExchangeRateResult result = ExchangeRateProvider.fetchAndProcessExchangeRates();
        Test.stopTest();
        
        // Assertions
        System.assertNotEquals(null, result, 'Result should not be null');
        System.assertEquals(false, result.success, 'Result should not be successful');
        System.assert(result.errors.size() > 0, 'Should have error messages');
    }
    
    /**
     * @description Test getting latest exchange rates
     */
    @IsTest
    static void testGetLatestExchangeRates() {
        Test.startTest();
        List<Exchange_Rate__c> rates = ExchangeRateProvider.getLatestExchangeRates();
        Test.stopTest();
        
        // Assertions
        System.assertNotEquals(null, rates, 'Rates should not be null');
        System.assert(rates.size() > 0, 'Should have exchange rates');
        
        // Verify all rates are latest
        for (Exchange_Rate__c rate : rates) {
            System.assertEquals(true, rate.Is_Latest__c, 'All rates should be latest');
        }
    }
    
    /**
     * @description Test getting exchange rates for specific date
     */
    @IsTest
    static void testGetExchangeRatesForDate() {
        Test.startTest();
        List<Exchange_Rate__c> rates = ExchangeRateProvider.getExchangeRatesForDate(TEST_RATE_DATE);
        Test.stopTest();
        
        // Assertions
        System.assertNotEquals(null, rates, 'Rates should not be null');
        System.assert(rates.size() > 0, 'Should have exchange rates for the date');
        
        // Verify all rates are for the specified date
        for (Exchange_Rate__c rate : rates) {
            System.assertEquals(TEST_RATE_DATE, rate.Rate_Date__c, 'All rates should be for the specified date');
        }
    }
    
    /**
     * @description Test getting exchange rates for non-existent date
     */
    @IsTest
    static void testGetExchangeRatesForDate_NoData() {
        Date futureDate = Date.today().addDays(30);
        
        Test.startTest();
        List<Exchange_Rate__c> rates = ExchangeRateProvider.getExchangeRatesForDate(futureDate);
        Test.stopTest();
        
        // Assertions
        System.assertNotEquals(null, rates, 'Rates should not be null');
        System.assertEquals(0, rates.size(), 'Should have no exchange rates for future date');
    }
    
    /**
     * @description Test exception handling
     */
    @IsTest
    static void testFetchAndProcessExchangeRates_Exception() {
        // This test would require more complex mocking to trigger exceptions
        // For now, we'll test with a null response
        Test.setMock(HttpCalloutMock.class, new MockCNBHttpResponse(null, 200));
        
        Test.startTest();
        ExchangeRateProvider.ExchangeRateResult result = ExchangeRateProvider.fetchAndProcessExchangeRates();
        Test.stopTest();
        
        // Assertions
        System.assertNotEquals(null, result, 'Result should not be null');
        System.assertEquals(false, result.success, 'Result should not be successful');
    }
    
    /**
     * @description Test currency creation
     */
    @IsTest
    static void testCurrencyCreation() {
        // This test verifies that currencies are created when they don't exist
        String newCurrencyCode = 'EUR';
        String newCurrencyName = 'Euro';
        String newCountry = 'European Union';
        
        // Create a mock XML response with new currency
        String mockXMLResponse = createMockCNBXMLResponseWithCurrency(newCurrencyCode, newCurrencyName, newCountry);
        Test.setMock(HttpCalloutMock.class, new MockCNBHttpResponse(mockXMLResponse, 200));
        
        Test.startTest();
        ExchangeRateProvider.ExchangeRateResult result = ExchangeRateProvider.fetchAndProcessExchangeRates();
        Test.stopTest();
        
        // Assertions
        System.assertEquals(true, result.success, 'Result should be successful');
        
        // Verify currency was created
        List<Currency__c> currencies = [SELECT Id, Currency_Code__c, Currency_Name__c, Country__c 
                                      FROM Currency__c WHERE Currency_Code__c = :newCurrencyCode];
        System.assertEquals(1, currencies.size(), 'Should have created new currency');
        System.assertEquals(newCurrencyName, currencies[0].Currency_Name__c, 'Currency name should match');
        System.assertEquals(newCountry, currencies[0].Country__c, 'Country should match');
    }
    
    /**
     * @description Test exchange rate update
     */
    @IsTest
    static void testExchangeRateUpdate() {
        // Create initial exchange rate
        Currency__c currency = [SELECT Id FROM Currency__c WHERE Currency_Code__c = :TEST_CURRENCY_CODE];
        Exchange_Rate__c initialRate = new Exchange_Rate__c(
            Currency__c = currency.Id,
        Rate_Date__c = TEST_RATE_DATE,
        Exchange_Rate__c = 20.000,
        Amount__c = 1,
        Currency_Code__c = TEST_CURRENCY_CODE,
        Data_Source__c = 'CNB',
        Last_Updated__c = DateTime.now().addDays(-1),
        Is_Latest__c = true
            );
        insert initialRate;
        
        // Create mock XML response with updated rate
        String mockXMLResponse = createMockCNBXMLResponseWithRate(TEST_CURRENCY_CODE, 25.000);
        Test.setMock(HttpCalloutMock.class, new MockCNBHttpResponse(mockXMLResponse, 200));
        
        Test.startTest();
        ExchangeRateProvider.ExchangeRateResult result = ExchangeRateProvider.fetchAndProcessExchangeRates();
        Test.stopTest();
        
        // Assertions
        System.assertEquals(true, result.success, 'Result should be successful');
        
        // Verify old rate is no longer latest
        List<Exchange_Rate__c> oldRates = [SELECT Id, Is_Latest__c FROM Exchange_Rate__c 
                                         WHERE Id = :initialRate.Id];
        System.assertEquals(false, oldRates[0].Is_Latest__c, 'Old rate should not be latest');
        
        // Verify new rate is latest
        List<Exchange_Rate__c> newRates = [SELECT Id, Exchange_Rate__c, Is_Latest__c 
                                         FROM Exchange_Rate__c 
                                         WHERE Currency_Code__c = :TEST_CURRENCY_CODE 
                                         AND Is_Latest__c = true];
        System.assertEquals(1, newRates.size(), 'Should have one latest rate');
        System.assertEquals(25.000, newRates[0].Exchange_Rate__c, 'Exchange rate should be updated');
    }
    
    /**
     * @description Creates mock CNB XML response
     * @return Mock XML response string
     */
    private static String createMockCNBXMLResponse() {
        return '<?xml version="1.0" encoding="UTF-8"?>' +
            '<kurzy datum="2024-01-15" poradi="1">' +
            '<radek zeme="USA" mena="dolar" mnozstvi="1" kod="USD" kurz="23.456"/>' +
            '<radek zeme="EMU" mena="euro" mnozstvi="1" kod="EUR" kurz="25.789"/>' +
            '<radek zeme="Velka Britanie" mena="libra" mnozstvi="1" kod="GBP" kurz="29.123"/>' +
            '</kurzy>';
    }
    
    /**
     * @description Creates mock CNB XML response with specific currency
     * @param currencyCode Currency code
     * @param currencyName Currency name
     * @param country Country name
     * @return Mock XML response string
     */
    private static String createMockCNBXMLResponseWithCurrency(String currencyCode, String currencyName, String country) {
        return '<?xml version="1.0" encoding="UTF-8"?>' +
            '<kurzy datum="2024-01-15" poradi="1">' +
            '<radek zeme="' + country + '" mena="' + currencyName + '" mnozstvi="1" kod="' + currencyCode + '" kurz="25.000"/>' +
            '</kurzy>';
    }
    
    /**
     * @description Creates mock CNB XML response with specific exchange rate
     * @param currencyCode Currency code
     * @param exchangeRate Exchange rate value
     * @return Mock XML response string
     */
    private static String createMockCNBXMLResponseWithRate(String currencyCode, Decimal exchangeRate) {
        return '<?xml version="1.0" encoding="UTF-8"?>' +
            '<kurzy datum="2024-01-15" poradi="1">' +
            '<radek zeme="USA" mena="dolar" mnozstvi="1" kod="' + currencyCode + '" kurz="' + exchangeRate + '"/>' +
            '</kurzy>';
    }
    
    /**
     * @description Mock HTTP response class
     */
    private class MockCNBHttpResponse implements HttpCalloutMock {
        private String responseBody;
        private Integer statusCode;
        
        public MockCNBHttpResponse(String responseBody, Integer statusCode) {
            this.responseBody = responseBody;
            this.statusCode = statusCode;
        }
        
        public HttpResponse respond(HttpRequest request) {
            HttpResponse response = new HttpResponse();
            response.setStatusCode(this.statusCode);
            response.setBody(this.responseBody);
            response.setStatus('OK');
            return response;
        }
    }
}