/**
 * @description Scheduled job for daily exchange rate updates from Czech National Bank
 * @author CNB Exchange Rates Team
 * @version 1.0
 * @since 2024
 */
public with sharing class ExchangeRateScheduler implements Schedulable, Database.Batchable<SObject> {
    
    private static final String JOB_NAME_PREFIX = 'CNB Exchange Rate Update';
    private static final String CRON_EXPRESSION_DAILY = '0 0 16 * * ?'; // 4:00 PM daily (after CNB updates at 2:30 PM)
    private static final String CRON_EXPRESSION_WEEKDAYS = '0 0 16 ? * MON-FRI'; // 4:00 PM weekdays only
    
    /**
     * @description Execute method for Schedulable interface
     * @param sc SchedulableContext
     */
    public void execute(SchedulableContext sc) {
        try {
            System.debug('Starting scheduled exchange rate update job');
            
            // Check if it's a weekday (CNB doesn't update on weekends)
            if (isWeekday()) {
                // Start batch job to process exchange rates
                ExchangeRateScheduler batchJob = new ExchangeRateScheduler();
                Database.executeBatch(batchJob, 10);
                
                System.debug('Exchange rate update batch job started');
            } else {
                System.debug('Skipping exchange rate update - not a weekday');
            }
            
        } catch (Exception e) {
            System.debug(LoggingLevel.ERROR, 'Error in scheduled exchange rate update: ' + e.getMessage());
            System.debug(LoggingLevel.ERROR, 'Stack trace: ' + e.getStackTraceString());
            
            // Log error to custom object or send notification
            logSchedulerError(e);
        }
    }
    
    /**
     * @description Batch start method
     * @param bc BatchableContext
     * @return Database.QueryLocator
     */
    public Database.QueryLocator start(Database.BatchableContext bc) {
        // Return empty query locator since we don't need to process existing records
        return Database.getQueryLocator('SELECT Id FROM Currency__c LIMIT 0');
    }
    
    /**
     * @description Batch execute method
     * @param bc BatchableContext
     * @param scope List of SObject records
     */
    public void execute(Database.BatchableContext bc, List<SObject> scope) {
        try {
            // Fetch and process exchange rates
            ExchangeRateProvider.ExchangeRateResult result = ExchangeRateProvider.fetchAndProcessExchangeRates();
            
            if (result.success) {
                System.debug('Exchange rate update completed successfully. Processed: ' + result.processedCount);
            } else {
                System.debug(LoggingLevel.ERROR, 'Exchange rate update failed: ' + result.message);
                for (String error : result.errors) {
                    System.debug(LoggingLevel.ERROR, 'Error: ' + error);
                }
            }
            
        } catch (Exception e) {
            System.debug(LoggingLevel.ERROR, 'Error in batch execute: ' + e.getMessage());
            System.debug(LoggingLevel.ERROR, 'Stack trace: ' + e.getStackTraceString());
        }
    }
    
    /**
     * @description Batch finish method
     * @param bc BatchableContext
     */
    public void finish(Database.BatchableContext bc) {
        System.debug('Exchange rate update batch job completed');
        
        // Optional: Send notification or update custom object with completion status
        logSchedulerCompletion();
    }
    
    /**
     * @description Checks if current day is a weekday
     * @return Boolean indicating if it's a weekday
     */
    private Boolean isWeekday() {
        DateTime now = DateTime.now();
        String dayOfWeek = now.format('EEEE');
        return dayOfWeek != 'Saturday' && dayOfWeek != 'Sunday';
    }
    
    /**
     * @description Logs scheduler errors
     * @param e Exception that occurred
     */
    private void logSchedulerError(Exception e) {
        // In a production environment, you might want to:
        // 1. Create a custom object to log errors
        // 2. Send email notifications
        // 3. Create platform events
        // 4. Use custom logging framework
        
        System.debug(LoggingLevel.ERROR, 'Scheduler Error Logged: ' + e.getMessage());
    }
    
    /**
     * @description Logs scheduler completion
     */
    private void logSchedulerCompletion() {
        // In a production environment, you might want to:
        // 1. Update a custom object with completion status
        // 2. Send success notifications
        // 3. Update monitoring dashboards
        
        System.debug('Scheduler Completion Logged');
    }
    
    /**
     * @description Schedules the daily exchange rate update job
     * @return String Job ID
     */
    public static String scheduleDailyUpdate() {
        try {
            // Remove any existing scheduled jobs with the same name
            removeExistingScheduledJobs();
            
            // Schedule new job
            ExchangeRateScheduler scheduler = new ExchangeRateScheduler();
            String jobId = System.schedule(JOB_NAME_PREFIX + ' - ' + DateTime.now().format('yyyy-MM-dd HH:mm:ss'),
            CRON_EXPRESSION_WEEKDAYS,
            scheduler);
            
            System.debug('Exchange rate update job scheduled with ID: ' + jobId);
            return jobId;
            
        } catch (Exception e) {
            System.debug(LoggingLevel.ERROR, 'Failed to schedule exchange rate update: ' + e.getMessage());
            throw e;
        }
    }
    
    /**
     * @description Schedules the exchange rate update for weekdays only
     * @return String Job ID
     */
    public static String scheduleWeekdayUpdate() {
        try {
            // Remove any existing scheduled jobs with the same name
            removeExistingScheduledJobs();
            
            // Schedule new job for weekdays only
            ExchangeRateScheduler scheduler = new ExchangeRateScheduler();
            String jobId = System.schedule(JOB_NAME_PREFIX + ' (Weekdays) - ' + DateTime.now().format('yyyy-MM-dd HH:mm:ss'),
            CRON_EXPRESSION_WEEKDAYS,
            scheduler);
            
            System.debug('Weekday exchange rate update job scheduled with ID: ' + jobId);
            return jobId;
            
        } catch (Exception e) {
            System.debug(LoggingLevel.ERROR, 'Failed to schedule weekday exchange rate update: ' + e.getMessage());
            throw e;
        }
    }
    
    /**
     * @description Removes existing scheduled jobs with the same name pattern
     */
    private static void removeExistingScheduledJobs() {
        try {
            List<CronTrigger> existingJobs = [
                SELECT Id, CronJobDetail.Name, State
                FROM CronTrigger
                WHERE CronJobDetail.Name LIKE :JOB_NAME_PREFIX + '%'
                AND State IN ('WAITING', 'ACQUIRED', 'EXECUTING')
            ];
            
            for (CronTrigger job : existingJobs) {
                System.abortJob(job.Id);
                System.debug('Aborted existing job: ' + job.CronJobDetail.Name);
            }
            
        } catch (Exception e) {
            System.debug(LoggingLevel.WARN, 'Error removing existing scheduled jobs: ' + e.getMessage());
        }
    }
    
    /**
     * @description Gets information about scheduled exchange rate jobs
     * @return List of scheduled job information
     */
    public static List<ScheduledJobInfo> getScheduledJobInfo() {
        List<ScheduledJobInfo> jobInfoList = new List<ScheduledJobInfo>();
        
        try {
            List<CronTrigger> jobs = [
                SELECT Id, CronJobDetail.Name, CronExpression, NextFireTime, State, 
                       PreviousFireTime, StartTime, EndTime
                FROM CronTrigger
                WHERE CronJobDetail.Name LIKE :JOB_NAME_PREFIX + '%'
                ORDER BY NextFireTime
            ];
            
            for (CronTrigger job : jobs) {
                ScheduledJobInfo info = new ScheduledJobInfo();
                info.jobId = job.Id;
                info.jobName = job.CronJobDetail.Name;
                info.cronExpression = job.CronExpression;
                info.nextFireTime = job.NextFireTime;
                info.state = job.State;
                info.previousFireTime = job.PreviousFireTime;
                info.startTime = job.StartTime;
                info.endTime = job.EndTime;
                
                jobInfoList.add(info);
            }
            
        } catch (Exception e) {
            System.debug(LoggingLevel.ERROR, 'Error getting scheduled job info: ' + e.getMessage());
        }
        
        return jobInfoList;
    }
    
    /**
     * @description Information class for scheduled jobs
     */
    public class ScheduledJobInfo {
        public String jobId { get; set; }
        public String jobName { get; set; }
        public String cronExpression { get; set; }
        public DateTime nextFireTime { get; set; }
        public String state { get; set; }
        public DateTime previousFireTime { get; set; }
        public DateTime startTime { get; set; }
        public DateTime endTime { get; set; }
    }
}