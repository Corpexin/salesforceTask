/**
 * @description Test class for ExchangeRateScheduler
 * @author CNB Exchange Rates Team
 * @version 1.0
 * @since 2024
 */
@IsTest
private class ExchangeRateSchedulerTest {
    
    /**
     * @description Test data setup
     */
    @TestSetup
    static void setupTestData() {
        // Create test currency
        Currency__c testCurrency = new Currency__c(
            Currency_Code__c = 'USD',
        Currency_Name__c = 'US Dollar',
        Country__c = 'United States',
        Is_Active__c = true
            );
        insert testCurrency;
    }
    
    /**
     * @description Test scheduler execution
     */
    @IsTest
    static void testSchedulerExecution() {
        // Mock HTTP response
        String mockXMLResponse = createMockCNBXMLResponse();
        Test.setMock(HttpCalloutMock.class, new MockCNBHttpResponse(mockXMLResponse, 200));
        
        Test.startTest();
        
        // Create and execute scheduler
        ExchangeRateScheduler scheduler = new ExchangeRateScheduler();
        SchedulableContext sc = null; // In real scenario, this would be provided by the system
        scheduler.execute(sc);
        
        Test.stopTest();
        
        // Verify that exchange rates were processed
        List<Exchange_Rate__c> rates = [SELECT Id FROM Exchange_Rate__c];
        System.assert(rates.size() > 0, 'Should have created exchange rates');
    }
    
    /**
     * @description Test batch execution
     */
    @IsTest
    static void testBatchExecution() {
        // Mock HTTP response
        String mockXMLResponse = createMockCNBXMLResponse();
        Test.setMock(HttpCalloutMock.class, new MockCNBHttpResponse(mockXMLResponse, 200));
        
        Test.startTest();
        
        // Create and execute batch
        ExchangeRateScheduler batch = new ExchangeRateScheduler();
        Database.BatchableContext bc = null; // In real scenario, this would be provided by the system
        List<SObject> scope = new List<SObject>();
        
        batch.start(bc);
        batch.execute(bc, scope);
        batch.finish(bc);
        
        Test.stopTest();
        
        // Verify that exchange rates were processed
        List<Exchange_Rate__c> rates = [SELECT Id FROM Exchange_Rate__c];
        System.assert(rates.size() > 0, 'Should have created exchange rates');
    }
    
    /**
     * @description Test scheduling daily update
     */
    @IsTest
    static void testScheduleDailyUpdate() {
        Test.startTest();
        String jobId = ExchangeRateScheduler.scheduleDailyUpdate();
        Test.stopTest();
        
        // Assertions
        System.assertNotEquals(null, jobId, 'Job ID should not be null');
        System.assert(jobId.length() > 0, 'Job ID should not be empty');
        
        // Verify job was scheduled
        List<CronTrigger> jobs = [SELECT Id, CronJobDetail.Name FROM CronTrigger WHERE Id = :jobId];
        System.assertEquals(1, jobs.size(), 'Should have scheduled one job');
        System.assert(jobs[0].CronJobDetail.Name.contains('CNB Exchange Rate Update'), 'Job name should contain expected text');
    }
    
    /**
     * @description Test scheduling weekday update
     */
    @IsTest
    static void testScheduleWeekdayUpdate() {
        Test.startTest();
        String jobId = ExchangeRateScheduler.scheduleWeekdayUpdate();
        Test.stopTest();
        
        // Assertions
        System.assertNotEquals(null, jobId, 'Job ID should not be null');
        System.assert(jobId.length() > 0, 'Job ID should not be empty');
        
        // Verify job was scheduled
        List<CronTrigger> jobs = [SELECT Id, CronJobDetail.Name FROM CronTrigger WHERE Id = :jobId];
        System.assertEquals(1, jobs.size(), 'Should have scheduled one job');
        System.assert(jobs[0].CronJobDetail.Name.contains('CNB Exchange Rate Update'), 'Job name should contain expected text');
    }
    
    /**
     * @description Test getting scheduled job info
     */
    @IsTest
    static void testGetScheduledJobInfo() {
        // Schedule a job first
        String jobId = ExchangeRateScheduler.scheduleDailyUpdate();
        
        Test.startTest();
        List<ExchangeRateScheduler.ScheduledJobInfo> jobInfoList = ExchangeRateScheduler.getScheduledJobInfo();
        Test.stopTest();
        
        // Assertions
        System.assertNotEquals(null, jobInfoList, 'Job info list should not be null');
        System.assert(jobInfoList.size() > 0, 'Should have at least one scheduled job');
        
        // Verify job info
        ExchangeRateScheduler.ScheduledJobInfo jobInfo = jobInfoList[0];
        System.assertNotEquals(null, jobInfo.jobId, 'Job ID should not be null');
        System.assertNotEquals(null, jobInfo.jobName, 'Job name should not be null');
        System.assertNotEquals(null, jobInfo.cronExpression, 'Cron expression should not be null');
    }
    
    /**
     * @description Test scheduler execution with HTTP error
     */
    @IsTest
    static void testSchedulerExecution_HttpError() {
        // Mock HTTP error response
        Test.setMock(HttpCalloutMock.class, new MockCNBHttpResponse('', 500));
        
        Test.startTest();
        
        // Create and execute scheduler
        ExchangeRateScheduler scheduler = new ExchangeRateScheduler();
        SchedulableContext sc = null;
        scheduler.execute(sc);
        
        Test.stopTest();
        
        // Verify that no exchange rates were created due to error
        List<Exchange_Rate__c> rates = [SELECT Id FROM Exchange_Rate__c];
        System.assertEquals(0, rates.size(), 'Should not have created exchange rates due to error');
    }
    
    /**
     * @description Test scheduler execution on weekend
     */
    @IsTest
    static void testSchedulerExecution_Weekend() {
        // This test would require more complex setup to simulate weekend
        // For now, we'll test the basic execution
        
        String mockXMLResponse = createMockCNBXMLResponse();
        Test.setMock(HttpCalloutMock.class, new MockCNBHttpResponse(mockXMLResponse, 200));
        
        Test.startTest();
        
        ExchangeRateScheduler scheduler = new ExchangeRateScheduler();
        SchedulableContext sc = null;
        scheduler.execute(sc);
        
        Test.stopTest();
        
        // The scheduler should still execute, but the logic inside checks for weekdays
        // In a real scenario, we'd need to mock the date/time to test weekend behavior
    }
    
    /**
     * @description Test exception handling in scheduler
     */
    @IsTest
    static void testSchedulerExecution_Exception() {
        // This test would require more complex mocking to trigger exceptions
        // For now, we'll test with a null response
        
        Test.setMock(HttpCalloutMock.class, new MockCNBHttpResponse(null, 200));
        
        Test.startTest();
        
        ExchangeRateScheduler scheduler = new ExchangeRateScheduler();
        SchedulableContext sc = null;
        scheduler.execute(sc);
        
        Test.stopTest();
        
        // The scheduler should handle the exception gracefully
        // No assertions needed as the method should not throw exceptions
    }
    
    /**
     * @description Test removing existing scheduled jobs
     */
    @IsTest
    static void testRemoveExistingScheduledJobs() {
        // Schedule multiple jobs
        String jobId1 = ExchangeRateScheduler.scheduleDailyUpdate();
        String jobId2 = ExchangeRateScheduler.scheduleWeekdayUpdate();
        
        Test.startTest();
        
        // Schedule another job (this should remove existing ones)
        String jobId3 = ExchangeRateScheduler.scheduleDailyUpdate();
        
        Test.stopTest();
        
        // Verify that we have jobs scheduled
        List<CronTrigger> jobs = [SELECT Id FROM CronTrigger WHERE CronJobDetail.Name LIKE 'CNB Exchange Rate Update%'];
        System.assert(jobs.size() > 0, 'Should have scheduled jobs');
        
        // The exact number depends on the implementation of removeExistingScheduledJobs
        // In this test, we're mainly verifying that the method doesn't throw exceptions
    }
    
    /**
     * @description Test batch execution with empty scope
     */
    @IsTest
    static void testBatchExecution_EmptyScope() {
        String mockXMLResponse = createMockCNBXMLResponse();
        Test.setMock(HttpCalloutMock.class, new MockCNBHttpResponse(mockXMLResponse, 200));
        
        Test.startTest();
        
        ExchangeRateScheduler batch = new ExchangeRateScheduler();
        Database.BatchableContext bc = null;
        List<SObject> emptyScope = new List<SObject>();
        
        batch.start(bc);
        batch.execute(bc, emptyScope);
        batch.finish(bc);
        
        Test.stopTest();
        
        // Verify that exchange rates were still processed despite empty scope
        List<Exchange_Rate__c> rates = [SELECT Id FROM Exchange_Rate__c];
        System.assert(rates.size() > 0, 'Should have created exchange rates even with empty scope');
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