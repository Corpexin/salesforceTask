/**
 * @description Test class for ExchangeRatesController
 * @author CNB Exchange Rates Team
 * @version 1.0
 * @since 2024
 */
@IsTest
private class ExchangeRatesControllerTest {
    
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
        
        // Create test exchange rates
        List<Exchange_Rate__c> testRates = new List<Exchange_Rate__c>();
        
        // Latest rate
        testRates.add(new Exchange_Rate__c(
            Currency__c = testCurrency.Id,
        Rate_Date__c = TEST_RATE_DATE,
        Exchange_Rate__c = TEST_EXCHANGE_RATE,
        Amount__c = TEST_AMOUNT,
        Currency_Code__c = TEST_CURRENCY_CODE,
        Data_Source__c = 'CNB',
        Last_Updated__c = DateTime.now(),
        Is_Latest__c = true
            ));
        
        // Historical rate
        testRates.add(new Exchange_Rate__c(
            Currency__c = testCurrency.Id,
        Rate_Date__c = TEST_RATE_DATE.addDays(-1),
        Exchange_Rate__c = 22.500,
        Amount__c = TEST_AMOUNT,
        Currency_Code__c = TEST_CURRENCY_CODE,
        Data_Source__c = 'CNB',
        Last_Updated__c = DateTime.now().addDays(-1),
        Is_Latest__c = false
            ));
        
        insert testRates;
        
        // Create additional currencies for testing
        List<Currency__c> additionalCurrencies = new List<Currency__c>();
        
        additionalCurrencies.add(new Currency__c(
            Currency_Code__c = 'EUR',
        Currency_Name__c = 'Euro',
        Country__c = 'European Union',
        Is_Active__c = true
            ));
        
        additionalCurrencies.add(new Currency__c(
            Currency_Code__c = 'GBP',
        Currency_Name__c = 'British Pound',
        Country__c = 'United Kingdom',
        Is_Active__c = true
            ));
        
        insert additionalCurrencies;
        
        // Create additional exchange rates
        List<Exchange_Rate__c> additionalRates = new List<Exchange_Rate__c>();
        
        additionalRates.add(new Exchange_Rate__c(
            Currency__c = additionalCurrencies[0].Id,
        Rate_Date__c = TEST_RATE_DATE,
        Exchange_Rate__c = 25.789,
        Amount__c = 1,
        Currency_Code__c = 'EUR',
        Data_Source__c = 'CNB',
        Last_Updated__c = DateTime.now(),
        Is_Latest__c = true
            ));
        
        additionalRates.add(new Exchange_Rate__c(
            Currency__c = additionalCurrencies[1].Id,
        Rate_Date__c = TEST_RATE_DATE,
        Exchange_Rate__c = 29.123,
        Amount__c = 1,
        Currency_Code__c = 'GBP',
        Data_Source__c = 'CNB',
        Last_Updated__c = DateTime.now(),
        Is_Latest__c = true
            ));
        
        insert additionalRates;
    }
    
    /**
     * @description Test controller initialization
     */
    @IsTest
    static void testControllerInitialization() {
        Test.startTest();
        ExchangeRatesController controller = new ExchangeRatesController();
        Test.stopTest();
        
        // Assertions
        System.assertNotEquals(null, controller.exchangeRates, 'Exchange rates should not be null');
        System.assert(controller.exchangeRates.size() > 0, 'Should have exchange rates loaded');
        System.assertEquals(Date.today(), controller.selectedDate, 'Selected date should be today');
        System.assertEquals('', controller.currencyFilter, 'Currency filter should be empty');
        System.assertNotEquals(null, controller.statusMessage, 'Status message should not be null');
        System.assertEquals(false, controller.isLoading, 'Should not be loading initially');
    }
    
    /**
     * @description Test loading exchange rates
     */
    @IsTest
    static void testLoadExchangeRates() {
        ExchangeRatesController controller = new ExchangeRatesController();
        
        Test.startTest();
        controller.loadExchangeRates();
        Test.stopTest();
        
        // Assertions
        System.assertNotEquals(null, controller.exchangeRates, 'Exchange rates should not be null');
        System.assert(controller.exchangeRates.size() > 0, 'Should have exchange rates loaded');
        System.assertEquals(false, controller.isLoading, 'Should not be loading after completion');
    }
    
    /**
     * @description Test refreshing exchange rates
     */
    @IsTest
    static void testRefreshRates() {
        ExchangeRatesController controller = new ExchangeRatesController();
        
        Test.startTest();
        controller.refreshRates();
        Test.stopTest();
        
        // Assertions
        System.assertNotEquals(null, controller.exchangeRates, 'Exchange rates should not be null');
        System.assert(controller.exchangeRates.size() > 0, 'Should have exchange rates loaded');
    }
    
    /**
     * @description Test updating from CNB
     */
    @IsTest
    static void testUpdateFromCNB() {
        // Mock HTTP response
        String mockXMLResponse = createMockCNBXMLResponse();
        Test.setMock(HttpCalloutMock.class, new MockCNBHttpResponse(mockXMLResponse, 200));
        
        ExchangeRatesController controller = new ExchangeRatesController();
        
        Test.startTest();
        controller.updateFromCNB();
        Test.stopTest();
        
        // Assertions
        System.assertNotEquals(null, controller.statusMessage, 'Status message should not be null');
        System.assertEquals(false, controller.isLoading, 'Should not be loading after completion');
    }
    
    /**
     * @description Test updating from CNB with error
     */
    @IsTest
    static void testUpdateFromCNB_Error() {
        // Mock HTTP error response
        Test.setMock(HttpCalloutMock.class, new MockCNBHttpResponse('', 500));
        
        ExchangeRatesController controller = new ExchangeRatesController();
        
        Test.startTest();
        controller.updateFromCNB();
        Test.stopTest();
        
        // Assertions
        System.assertNotEquals(null, controller.statusMessage, 'Status message should not be null');
        System.assert(controller.statusMessage.contains('Failed'), 'Status message should indicate failure');
        System.assertEquals(false, controller.isLoading, 'Should not be loading after completion');
    }
    
    /**
     * @description Test resetting filters
     */
    @IsTest
    static void testResetFilters() {
        ExchangeRatesController controller = new ExchangeRatesController();
        
        // Set some filter values
        controller.selectedDate = Date.today().addDays(-5);
        controller.currencyFilter = 'USD';
        
        Test.startTest();
        controller.resetFilters();
        Test.stopTest();
        
        // Assertions
        System.assertEquals(Date.today(), controller.selectedDate, 'Selected date should be reset to today');
        System.assertEquals('', controller.currencyFilter, 'Currency filter should be reset to empty');
    }
    
    /**
     * @description Test currency filtering
     */
    @IsTest
    static void testCurrencyFiltering() {
        ExchangeRatesController controller = new ExchangeRatesController();
        
        // Set currency filter
        controller.currencyFilter = 'USD';
        
        Test.startTest();
        controller.loadExchangeRates();
        Test.stopTest();
        
        // Assertions
        System.assertNotEquals(null, controller.exchangeRates, 'Exchange rates should not be null');
        
        // Verify all rates match the filter
        for (Exchange_Rate__c rate : controller.exchangeRates) {
            System.assert(rate.Currency_Code__c.contains('USD'), 'All rates should contain USD');
        }
    }
    
    /**
     * @description Test date filtering
     */
    @IsTest
    static void testDateFiltering() {
        ExchangeRatesController controller = new ExchangeRatesController();
        
        // Set date filter to yesterday
        controller.selectedDate = Date.today().addDays(-1);
        
        Test.startTest();
        controller.loadExchangeRates();
        Test.stopTest();
        
        // Assertions
        System.assertNotEquals(null, controller.exchangeRates, 'Exchange rates should not be null');
        
        // Verify all rates are for the selected date
        for (Exchange_Rate__c rate : controller.exchangeRates) {
            System.assertEquals(controller.selectedDate, rate.Rate_Date__c, 'All rates should be for the selected date');
        }
    }
    
    /**
     * @description Test getting exchange rates for specific currency
     */
    @IsTest
    static void testGetExchangeRatesForCurrency() {
        ExchangeRatesController controller = new ExchangeRatesController();
        
        Test.startTest();
        List<Exchange_Rate__c> rates = controller.getExchangeRatesForCurrency(TEST_CURRENCY_CODE);
        Test.stopTest();
        
        // Assertions
        System.assertNotEquals(null, rates, 'Rates should not be null');
        System.assert(rates.size() > 0, 'Should have exchange rates for the currency');
        
        // Verify all rates are for the specified currency
        for (Exchange_Rate__c rate : rates) {
            System.assertEquals(TEST_CURRENCY_CODE, rate.Currency_Code__c, 'All rates should be for the specified currency');
        }
    }
    
    /**
     * @description Test getting exchange rates for non-existent currency
     */
    @IsTest
    static void testGetExchangeRatesForCurrency_NotFound() {
        ExchangeRatesController controller = new ExchangeRatesController();
        
        Test.startTest();
        List<Exchange_Rate__c> rates = controller.getExchangeRatesForCurrency('XYZ');
        Test.stopTest();
        
        // Assertions
        System.assertNotEquals(null, rates, 'Rates should not be null');
        System.assertEquals(0, rates.size(), 'Should have no exchange rates for non-existent currency');
    }
    
    /**
     * @description Test getting available currency codes
     */
    @IsTest
    static void testGetAvailableCurrencyCodes() {
        ExchangeRatesController controller = new ExchangeRatesController();
        controller.loadExchangeRates();
        
        Test.startTest();
        List<String> currencyCodes = controller.getAvailableCurrencyCodes();
        Test.stopTest();
        
        // Assertions
        System.assertNotEquals(null, currencyCodes, 'Currency codes should not be null');
        System.assert(currencyCodes.size() > 0, 'Should have currency codes');
        System.assert(currencyCodes.contains(TEST_CURRENCY_CODE), 'Should contain test currency code');
    }
    
    /**
     * @description Test getting exchange rate statistics
     */
    @IsTest
    static void testGetExchangeRateStatistics() {
        ExchangeRatesController controller = new ExchangeRatesController();
        controller.loadExchangeRates();
        
        Test.startTest();
        Map<String, Object> stats = controller.getExchangeRateStatistics();
        Test.stopTest();
        
        // Assertions
        System.assertNotEquals(null, stats, 'Statistics should not be null');
        System.assert(stats.containsKey('totalRates'), 'Should have total rates');
        System.assert(stats.containsKey('totalCurrencies'), 'Should have total currencies');
        System.assert((Integer)stats.get('totalRates') > 0, 'Should have some rates');
        System.assert((Integer)stats.get('totalCurrencies') > 0, 'Should have some currencies');
    }
    
    /**
     * @description Test getting page title
     */
    @IsTest
    static void testGetPageTitle() {
        ExchangeRatesController controller = new ExchangeRatesController();
        
        Test.startTest();
        String title = controller.getPageTitle();
        Test.stopTest();
        
        // Assertions
        System.assertNotEquals(null, title, 'Title should not be null');
        System.assert(title.contains('CNB Exchange Rates'), 'Title should contain expected text');
    }
    
    /**
     * @description Test checking if rates are loaded
     */
    @IsTest
    static void testGetHasRates() {
        ExchangeRatesController controller = new ExchangeRatesController();
        
        Test.startTest();
        Boolean hasRates = controller.getHasRates();
        Test.stopTest();
        
        // Assertions
        System.assertEquals(true, hasRates, 'Should have rates loaded');
    }
    
    /**
     * @description Test getting rate count
     */
    @IsTest
    static void testGetRateCount() {
        ExchangeRatesController controller = new ExchangeRatesController();
        
        Test.startTest();
        Integer rateCount = controller.getRateCount();
        Test.stopTest();
        
        // Assertions
        System.assert(rateCount > 0, 'Should have some rates');
    }
    
    /**
     * @description Test scheduling daily update
     */
    @IsTest
    static void testScheduleDailyUpdate() {
        ExchangeRatesController controller = new ExchangeRatesController();
        
        Test.startTest();
        controller.scheduleDailyUpdate();
        Test.stopTest();
        
        // Assertions
        System.assertNotEquals(null, controller.statusMessage, 'Status message should not be null');
        System.assert(controller.statusMessage.contains('scheduled'), 'Status message should indicate scheduling');
    }
    
    /**
     * @description Test scheduling weekday update
     */
    @IsTest
    static void testScheduleWeekdayUpdate() {
        ExchangeRatesController controller = new ExchangeRatesController();
        
        Test.startTest();
        controller.scheduleWeekdayUpdate();
        Test.stopTest();
        
        // Assertions
        System.assertNotEquals(null, controller.statusMessage, 'Status message should not be null');
        System.assert(controller.statusMessage.contains('scheduled'), 'Status message should indicate scheduling');
    }
    
    /**
     * @description Test loading scheduler info
     */
    @IsTest
    static void testLoadSchedulerInfo() {
        ExchangeRatesController controller = new ExchangeRatesController();
        
        Test.startTest();
        controller.loadSchedulerInfo();
        Test.stopTest();
        
        // Assertions
        System.assertNotEquals(null, controller.scheduledJobs, 'Scheduled jobs should not be null');
    }
    
    /**
     * @description Test controller with no exchange rates
     */
    @IsTest
    static void testControllerWithNoRates() {
        // Delete all exchange rates
        delete [SELECT Id FROM Exchange_Rate__c];
        
        Test.startTest();
        ExchangeRatesController controller = new ExchangeRatesController();
        Test.stopTest();
        
        // Assertions
        System.assertNotEquals(null, controller.exchangeRates, 'Exchange rates should not be null');
        System.assertEquals(0, controller.exchangeRates.size(), 'Should have no exchange rates');
        System.assertEquals(false, controller.getHasRates(), 'Should not have rates');
        System.assertEquals(0, controller.getRateCount(), 'Should have zero rate count');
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