        
        
        
        
--EXEC DBA.STAGETODBO                                  
CREATE PROCEDURE [stage].[sp_DataIO_Move_FML_to_DataIO_NYLIFE]                                    
       (                                      
        @intClientID  int,                                      
        @intJobID    int,                                      
        @intSystemID  int,                                      
        @intDirectionFlag int                                      
       )                                      
                                      
                                      
AS                                      
                                      
                                      
/******************************************************************                                      
Purpose : This Proc will populate the DataIO table(s) with FLM data for NY Life                           
                                      
Table(s):         
DataIOFMLEvent           
DataIOFMLEventWorkSchedule        
DataIOFMLEventProtectionEligibility                                
DataIOFMLEventLeavePeriod          
        
                                           
Inputs  :   mapClientID                                      
   mapJobID                                      
   mapSystemID                                      
   mapDirectionFlag                                      
                                        
Returns :   None                                      
                                      
Authors :  G Finn   08/08/2011                              
                                      
History:                 
                                      
Notes:                                      
                                      
*******************************************************************/                                      
                                      
DECLARE @intError   int                                      
DECLARE @varMessage   varchar(2000)                                      
DECLARE @varSPName   varchar(100)                                      
DECLARE @varLogMsg   varchar(255)                                    
DECLARE @varDWGroupID  varchar(20)                                    
DECLARE @varClientGroupID varchar(20)                                    
                                    
DECLARE @intJobRunLogID  int                                      
DECLARE @vcRegValue   varchar(255)                                      
                                    
                     
                                    
DECLARE @dteRunDate DATETIME                        
                                    
                                    
SET  @varSPName = (SELECT Name FROM SysObjects WHERE ID = @@PROCID)                          
                          
              
                          
BEGIN TRY                               
                              
                            
                        
/******************************************************************                                        
  Set Run Date                                        
*******************************************************************/                                         
SET @varLogMsg = 'Set Run Date'                                
                              
EXEC sp_mapGetDBRegValue @intClientID,                               
       @intJobID,                               
       'JobRunDate',                              
       @vcRegValue OUTPUT                              
                                     
IF (@vcRegValue IS NULL OR ISDATE(@vcRegValue) = 0)                              
BEGIN                              
 SET @dteRunDate = CONVERT (VARCHAR(10),getdate(),101)                             
END                              
ELSE                              
BEGIN                              
 SET @dteRunDate = CONVERT(datetime, @vcRegValue)                  
END                              
                              
SET @vcRegValue = NULL                
                              
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                               
                              
                        
/******************************************************************                                        
  Get Pay Periods                                   
*******************************************************************/                             
                       
                                   
                                    
/******************************************************************                                      
  Get JobRunLogID                                      
*******************************************************************/                                      
 SET @varLogMsg = 'Get JobRunLogID'                                      
                                    
EXEC sp_mapGetDBRegValue @intClientID,                                       
       @intJobID,                                       
       'CurrentJobRunLogID',                                      
       @vcRegValue OUTPUT                                      
                                             
SET  @intJobRunLogID = @vcRegValue                                      
                                      
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                                       
                                    
                              
/*************************************************************************                                    
 Move FML data into the DataIOFMLEvent table                                    
*************************************************************************/                                     
             
SET  @varLogMsg = 'Move FML data into the DataIOFMLEvent table'                           
                                    
INSERT INTO         
 DataIOFMLEvent                                    
(        
 [mapJobID]        
   ,[mapJobRunLogID]        
   ,[mapDirectionFlag]        
   ,[mapSystemID]        
   ,[mapClientID]        
   ,[mapRecordType]        
   ,[mapActionCode]        
   ,[mapErrorCode]        
   ,[DataIOFMLEmployee_PartyID]        
   ,[EventID]        
   ,[BeginDate]        
   ,[EndDate]        
   ,[ProjectedEndDate]        
   ,[RequestDate]        
   ,[LastWorkDate]        
   ,[RTWDate]        
   ,[RTWDateTypeCode]        
   ,[HoursLast12MonthsQuantity]        
   ,[OpenLeaveIndicatorCode]        
   ,[ClosedReasonCode]        
   ,[EmployerApprovedLeaveIndicatorCode]        
   ,[ChronicConditionIndicatorCode]        
   ,[SicknessAccidentIndicatorCode]        
   ,[STDNotificationDate]        
   ,[DataIOFMLRefReasonForLeave_ID]        
   ,[DataIOFMLRefReasonForLeaveDescription_ID]        
   ,[ServiceAgreementID]        
   ,[LeaveApproverName]        
   ,[LeaveInitiatorName]        
   ,[IntakeCompleteTimestamp]         
   ,[CreateUserID]         
   ,[UpdateUserID]        
   ,[CreateDate]        
   ,[UpdateDate]        
           
)                                 
SELECT          
  @intJobID                  
 ,@intJobRunLogID        
 ,@intDirectionFlag                  
 ,@intSystemID                  
 ,@intClientID                  
 ,NULL                  
 ,NULL                  
 ,NULL        
 ,EV.[FMLEmployee_PartyID]        
 ,EV.[EventID]        
 ,EV.[BeginDate]        
 ,EV.[EndDate]        
 ,EV.[ProjectedEndDate]        
 ,EV.[RequestDate]        
 ,EV.[LastWorkDate]        
 ,EV.[RTWDate]        
 ,EV.[RTWDateTypeCode]        
 ,EV.[HoursLast12MonthsQuantity]        
 ,EV.[OpenLeaveIndicatorCode]        
 ,EV.[ClosedReasonCode]        
 ,EV.[EmployerApprovedLeaveIndicatorCode]        
 ,EV.[ChronicConditionIndicatorCode]        
 ,EV.[SicknessAccidentIndicatorCode]        
 ,EV.[STDNotificationDate]        
 ,EV.[FMLRefReasonForLeave_ID]        
 ,EV.[FMLRefReasonForLeaveDescription_ID]        
 ,EV.[ServiceAgreementID]        
 ,EV.[LeaveApproverName]        
 ,EV.[LeaveInitiatorName]        
 ,EV.[IntakeCompleteTimestamp]        
 ,EV.[CreateUserID]         
    ,EV.[UpdateUserID]        
 ,EV.[CreateDate]        
 ,EV.[UpdateDate]        
FROM         
 [FMLEvent] EV             
WHERE                                     
 EV.mapJobID = @intJobID                                    
AND        
 EV.mapJobRunDate=@dteRunDate                                  
                                
                      
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR                                     
                  
                  
        
        
        
        
/*************************************************************************                                    
 Move FML data into the DataIOFMLEventSTDClaim table                                    
*************************************************************************/                                     
             
SET  @varLogMsg = 'Move FML data into the DataIOFMLEventSTDClaim table'                      
                                    
INSERT INTO         
 DataIOFMLEventSTDClaim                                    
(        
     [mapJobID]        
 ,[mapJobRunLogID]        
 ,[mapDirectionFlag]        
 ,[mapSystemID]        
 ,[mapClientID]        
 ,[mapRecordType]        
 ,[mapActionCode]        
 ,[mapErrorCode]        
 ,[DataIOFMLEvent_EventID]        
 ,[ClaimID]        
 ,[ClaimSystemCode]        
 ,[CreateDate]        
 ,[UpdateDate]        
         
)                                 
SELECT          
 @intJobID                  
 ,@intJobRunLogID        
 ,@intDirectionFlag                  
 ,@intSystemID                  
 ,@intClientID                  
 ,NULL                  
 ,NULL                  
 ,NULL        
 ,EVSTD.[FMLEvent_EventID]        
 ,EVSTD.[ClaimID]        
 ,EVSTD.[ClaimSystemCode]        
 ,EVSTD.[CreateDate]        
 ,EVSTD.[UpdateDate]        
FROM         
 FMLEventSTDClaim EVSTD             
WHERE                                     
 EVSTD.mapJobID = @intJobID                                    
AND        
 EVSTD.mapJobRunDate=@dteRunDate                                                  
                                
                      
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR                                     
                  
                  
                             
/*************************************************************************                                    
 Move FML data into the DataIOFMLEventPeriod table                                    
*************************************************************************/                                     
             
SET  @varLogMsg = 'Move FML data into the DataIOFMLEventPeriod table'                           
                                    
INSERT INTO         
 DataIOFMLEventLeavePeriod                                    
(        
  [mapJobID]        
 ,[mapJobRunLogID]        
 ,[mapDirectionFlag]        
 ,[mapSystemID]        
 ,[mapClientID]        
 ,[mapRecordType]        
 ,[mapActionCode]        
 ,[mapErrorCode]        
 ,[PeriodID]        
 ,[PhaseID]        
 ,[DataIOFMLRefLeavePeriodClassification_ClassificationID]  
 ,[WorkScheduleID]        
 ,[DataIOFMLEvent_EventID]        
 ,[BeginDate]        
 ,[EndDate]        
 ,[RequestDate]        
 ,[PeriodTypeCode]        
 ,[CancelledIndicatorCode]        
 ,[HoursPerWeekScheduledOffQuantity]        
 ,[CreateDate]        
 ,[UpdateDate]        
)                                 
SELECT          
  @intJobID                  
 ,@intJobRunLogID        
 ,@intDirectionFlag                  
 ,@intSystemID                  
 ,@intClientID                  
 ,NULL                  
 ,NULL                  
 ,NULL        
 ,EP.[PeriodID]      
 ,EP.[PhaseID]        
 ,EP.[ClassID]        
 ,EP.[WorkScheduleID]        
 ,EP.[FMLEvent_EventID]        
 ,EP.[BeginDate]        
 ,EP.[EndDate]        
 ,EP.[RequestDate]        
 ,EP.[PeriodTypeCode]        
 ,EP.[CancelledIndicatorCode]        
 ,EP.[HoursPerWeekScheduledOffQuantity]        
 ,EP.[CreateDate]        
 ,EP.[UpdateDate]        
FROM         
 [FMLEventLeavePeriod] EP             
WHERE                                     
 EP.mapJobID = @intJobID                                    
AND        
 EP.mapJobRunDate=@dteRunDate                                                  
                                                         
     
                      
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR                                     
                         
                         
                         
         
                             
/*************************************************************************                                    
 Move FML data into the DataIOFMLEventProtectionEligibility table                                    
*************************************************************************/                                     
             
SET  @varLogMsg = 'Move FML data into the DataIOFMLEventProtectionEligibility table'                           
                                    
INSERT INTO         
 DataIOFMLEventProtectionEligibility                                    
(        
  [mapJobID]        
 ,[mapJobRunLogID]        
 ,[mapDirectionFlag]        
 ,[mapSystemID]        
 ,[mapClientID]        
 ,[mapRecordType]        
 ,[mapActionCode]        
 ,[mapErrorCode]        
 ,[DataIOFMLEvent_EventID]        
 ,[EligibilityReasonCode]        
 ,[EligibilityReasonOtherText]        
 ,[EligibilityIndicatorCode]        
 ,[SituationID]        
 ,[ProtectionTypeID]        
 ,[CreateDate]        
 ,[UpdateDate]        
)         
SELECT          
  @intJobID                  
 ,@intJobRunLogID        
 ,@intDirectionFlag                  
 ,@intSystemID                  
 ,@intClientID                  
 ,NULL                  
 ,NULL                  
 ,NULL        
 ,EPE.[FMLEvent_EventID]        
 ,EPE.[EligibilityReasonCode]        
 ,EPE.[EligibilityReasonOtherText]        
 ,EPE.[EligibilityIndicatorCode]        
 ,EPE.[SituationID]        
 ,EPE.[ProtectionTypeID]        
 ,EPE.[CreateDate]        
 ,EPE.[UpdateDate]        
FROM         
 FMLEventProtectionEligibility    EPE             
WHERE                                     
 EPE.mapJobID = @intJobID                                    
AND        
 EPE.mapJobRunDate=@dteRunDate                                                  
                                                                       
                                
                      
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR                                     
                                            
                         
                         
                         
        
                             
/*************************************************************************                                    
 Move FML data into the DataIOFMLEventWorkSchedule table                                    
*************************************************************************/                                     
             
SET  @varLogMsg = 'Move FML data into the DataIOFMLEventWorkSchedule table'                           
                                    
INSERT INTO         
 DataIOFMLEventWorkSchedule                                    
(        
  [mapJobID]        
 ,[mapJobRunLogID]        
 ,[mapDirectionFlag]        
 ,[mapSystemID]        
 ,[mapClientID]        
 ,[mapRecordType]        
 ,[mapActionCode]        
 ,[mapErrorCode]        
 ,[WorkScheduleID]        
 ,[DataIOFMLEvent_EventID]        
 ,[BeginDate]        
 ,[EndDate]        
 ,[AverageDaysWorkedPerWeekQuantity]        
 ,[AverageHoursWorkedPerWeekQuantity]        
 ,[MondayScheduledWorkdayIndicator]        
 ,[TuesdayScheduledWorkdayIndicator]        
 ,[WednesdayScheduledWorkdayIndicator]        
 ,[ThursdayScheduledWorkdayIndicator]        
 ,[FridayScheduledWorkdayIndicator]        
 ,[SaturdayScheduledWorkdayIndicator]        
 ,[SundayScheduledWorkdayIndicator]        
 ,[WorkScheduleVariesIndicatorCode]        
 ,[CreateDate]        
 ,[UpdateDate]        
           )         
SELECT          
  @intJobID                  
 ,@intJobRunLogID        
 ,@intDirectionFlag                  
 ,@intSystemID                  
 ,@intClientID                  
 ,NULL                  
 ,NULL                  
 ,NULL        
 ,EWS.[WorkScheduleID]        
 ,EWS.[FMLEvent_EventID]        
 ,EWS.[BeginDate]        
 ,EWS.[EndDate]        
 ,EWS.[AverageDaysWorkedPerWeekQuantity]        
 ,EWS.[AverageHoursWorkedPerWeekQuantity]        
 ,EWS.[MondayScheduledWorkdayIndicator]        
 ,EWS.[TuesdayScheduledWorkdayIndicator]        
 ,EWS.[WednesdayScheduledWorkdayIndicator]        
 ,EWS.[ThursdayScheduledWorkdayIndicator]        
 ,EWS.[FridayScheduledWorkdayIndicator]        
 ,EWS.[SaturdayScheduledWorkdayIndicator]        
 ,EWS.[SundayScheduledWorkdayIndicator]        
 ,EWS.[WorkScheduleVariesIndicatorCode]        
 ,EWS.[CreateDate]        
 ,EWS.[UpdateDate]        
FROM         
 FMLEventWorkSchedule    EWS           
WHERE                                     
 EWS.mapJobID = @intJobID                                    
AND        
 EWS.mapJobRunDate=@dteRunDate                                                  
                                                                       
                                
                      
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR                                     
                       
                       
                       
                       
                             
/*************************************************************************                                    
 Move FML data into the DataIOFMLEventPeriodProtectionStatus table                                    
*************************************************************************/                                     
             
SET  @varLogMsg = 'Move FML data into the DataIOFMLEventPeriodProtectionStatus table'                           
                                    
INSERT INTO         
 DataIOFMLEventLeavePeriodProtectionStatus                                    
(        
  [mapJobID]        
 ,[mapJobRunLogID]        
 ,[mapDirectionFlag]        
 ,[mapSystemID]        
 ,[mapClientID]        
 ,[mapRecordType]        
 ,[mapActionCode]        
 ,[mapErrorCode]        
 ,[DataIOFMLEvent_EventID]        
 ,[DataIOFMLEventLeavePeriod_PeriodID]        
 ,[ProtectionTypeID]        
 ,[ProtectionStatusID]        
 ,[ProtectionStatusDescription]        
 ,[DataIOFLMRefProtectionStatusReason_ID]        
 ,[DaysProtectionAvailable]        
 ,[HoursProtectionAvailable]        
 ,[MinutesProtectionAvailable]        
 ,[WeeksProtectionAvailable]        
 ,[DaysProtectionTaken]        
 ,[HoursProtectionTaken]        
 ,[MinutesProtectionTaken]        
 ,[WeeksProtectionTaken]        
 ,[CreateDate]        
 ,[UpdateDate]        
)         
SELECT          
  @intJobID                  
 ,@intJobRunLogID        
 ,@intDirectionFlag                  
 ,@intSystemID                  
 ,@intClientID                  
 ,NULL                  
 ,NULL                  
 ,NULL        
 ,EPPS.[FMLEvent_EventID]        
 ,EPPS.[FMLEventLeavePeriod_PeriodID]        
 ,EPPS.[ProtectionTypeID]        
 ,EPPS.[ProtectionStatusID]        
 ,EPPS.[ProtectionStatusDescription]        
 ,EPPS.[FLMRefProtectionStatusReason_ID]        
 ,EPPS.[DaysProtectionAvailable]        
 ,EPPS.[HoursProtectionAvailable]        
 ,EPPS.[MinutesProtectionAvailable]        
 ,EPPS.[WeeksProtectionAvailable]        
 ,EPPS.[DaysProtectionTaken]        
 ,EPPS.[HoursProtectionTaken]        
 ,EPPS.[MinutesProtectionTaken]        
 ,EPPS.[WeeksProtectionTaken]        
 ,EPPS.[CreateDate]        
 ,EPPS.[UpdateDate]        
FROM         
 FMLEventLeavePeriodProtectionStatus EPPS           
WHERE                                     
 EPPS.mapJobID = @intJobID                                    
AND        
 EPPS.mapJobRunDate=@dteRunDate                                
                                
                      
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR                                     
                       
                                
                                    
/*************************************************************************                                    
 Move FML data into the DataIOFMLEventLeavePeriodIntermittentAbsence table                                    
*************************************************************************/                                     
             
SET  @varLogMsg = 'Move FML data into the DataIOFMLEventLeavePeriodIntermittentAbsence table'                           
                                    
INSERT INTO         
 DataIOFMLEventLeavePeriodIntermittentAbsence                                    
(        
     [mapJobID]        
 ,[mapJobRunLogID]        
 ,[mapDirectionFlag]        
 ,[mapSystemID]        
 ,[mapClientID]        
 ,[mapRecordType]        
 ,[mapActionCode]        
 ,[mapErrorCode]        
 ,[IntermittentAbsenceID]        
 ,[DataIOFMLEvent_EventID]        
 ,[DataIOFMLEventLeavePeriod_PeriodID]        
 ,[BeginDate]        
 ,[EndDate]        
 ,[ReportDate]        
 ,[HoursAbsentQuantity]        
 ,[CreateDate]        
 ,[UpdateDate]        
         
)         
SELECT          
  @intJobID                  
 ,@intJobRunLogID        
 ,@intDirectionFlag                  
 ,@intSystemID                  
 ,@intClientID                  
 ,NULL                  
 ,NULL                  
 ,NULL        
 ,EPIM.[IntermittentAbsenceID]        
 ,EPIM.[FMLEvent_EventID]        
 ,EPIM.[FMLEventLeavePeriod_PeriodID]        
 ,EPIM.[BeginDate]        
 ,EPIM.[EndDate]        
 ,EPIM.[ReportDate]        
 ,EPIM.[HoursAbsentQuantity]        
 ,EPIM.[CreateDate]        
 ,EPIM.[UpdateDate]        
FROM         
 FMLEventLeavePeriodIntermittentAbsence EPIM        
WHERE                                     
 EPIM.mapJobID = @intJobID                                    
 AND        
 EPIM.mapJobRunDate=@dteRunDate                                
                                                         
                                
                      
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR                                     
                       
                       
                       
                                            
                               
                                    
/*************************************************************************                                    
 Move FML data into the DataIOFMLRefProtectionStatusReason table                                    
*************************************************************************/                                     
             
SET  @varLogMsg = 'Move FML data into the DataIOFMLRefProtectionStatusReason table'                           
                                    
INSERT INTO         
 DataIOFMLRefProtectionStatusReason                                    
(        
  [mapJobID]        
 ,[mapJobRunLogID]        
 ,[mapDirectionFlag]        
 ,[mapSystemID]        
 ,[mapClientID]        
 ,[mapRecordType]        
 ,[mapActionCode]        
 ,[mapErrorCode]        
 ,[ID]        
 ,[StatusID]        
 ,[ShortDescription]        
 ,[LongDescription]        
 ,[CreateDate]        
 ,[UpdateDate]        
)        
SELECT          
 @intJobID                  
 ,@intJobRunLogID        
 ,@intDirectionFlag                  
 ,@intSystemID       
 ,@intClientID                  
 ,NULL                  
 ,NULL                  
 ,NULL        
 ,REFPS.[ID]        
 ,REFPS.[StatusID]        
 ,REFPS.[ShortDescription]        
 ,REFPS.[LongDescription]        
 ,REFPS.[CreateDate]        
 ,REFPS.[UpdateDate]        
                   
FROM         
 FMLRefProtectionStatusReason REFPS        
WHERE                                     
 REFPS.mapJobID = @intJobID                                    
 AND        
 REFPS.mapJobRunDate=@dteRunDate                                
                                                                                  
                                
                      
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR                                     
                          
                          
                          
                          
/*************************************************************************                                    
 Move FML data into the DataIOFMLRefReasonForLeave table                                    
*************************************************************************/                                     
             
SET  @varLogMsg = 'Move FML data into the DataIOFMLRefReasonForLeave table'                         
                                    
INSERT INTO         
 DataIOFMLRefReasonForLeave                                    
(        
 [mapJobID]        
,[mapJobRunLogID]        
,[mapDirectionFlag]        
,[mapSystemID]        
,[mapClientID]        
,[mapRecordType]        
,[mapActionCode]        
,[mapErrorCode]        
,[ID]        
,[CategoryID]        
,[CategoryDescription]        
,[ShortDescription]        
,[LongDescription]        
,[ReportDescription]        
,[LeavePhaseRequired]        
,[CreateDate]        
,[UpdateDate]        
                 
)        
        
SELECT          
 @intJobID                  
 ,@intJobRunLogID        
 ,@intDirectionFlag                  
 ,@intSystemID                  
 ,@intClientID                  
 ,NULL                  
 ,NULL                  
 ,NULL        
 ,REFRL.[ID]        
 ,REFRL.[CategoryID]        
 ,REFRL.[CategoryDescription]        
 ,REFRL.[ShortDescription]        
 ,REFRL.[LongDescription]        
 ,REFRL.[ReportDescription]        
 ,REFRL.[LeavePhaseRequired]        
 ,REFRL.[CreateDate]        
 ,REFRL.[UpdateDate]        
         
FROM         
 FMLRefReasonForLeave REFRL        
WHERE                                     
 REFRL.mapJobID = @intJobID                                    
 AND        
 REFRL.mapJobRunDate=@dteRunDate                                
                                                                           
                                
                      
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR                                     
                                                      
                         
                         
                         
                                          
/*************************************************************************                                    
 Move FML data into the DataIOFMLRefReasonForLeaveDetailed table                                    
*************************************************************************/                                     
             
SET  @varLogMsg = 'Move FML data into the DataIOFMLRefReasonForLeaveDetailed table'                           
                                    
INSERT INTO         
 DataIOFMLRefReasonForLeaveDetailed                                    
(        
 [mapJobID]        
 ,[mapJobRunLogID]        
 ,[mapDirectionFlag]        
 ,[mapSystemID]        
 ,[mapClientID]        
 ,[mapRecordType]        
 ,[mapActionCode]        
 ,[mapErrorCode]        
 ,[ID]        
 ,[DataIOFMLRefReasonForLeave_ID]        
 ,[ShortDescription]        
 ,[LongDescription]        
 ,[CreateDate]        
 ,[UpdateDate]        
        
                 
)        
        
SELECT          
 @intJobID                  
 ,@intJobRunLogID        
 ,@intDirectionFlag                  
 ,@intSystemID                  
 ,@intClientID                  
 ,NULL                  
 ,NULL                  
 ,NULL        
 ,REFRLD.[ID]        
 ,REFRLD.[FMLRefReasonForLeave_ID]        
 ,REFRLD.[ShortDescription]        
 ,REFRLD.[LongDescription]        
 ,REFRLD.[CreateDate]        
 ,REFRLD.[UpdateDate]        
FROM         
 FMLRefReasonForLeaveDetailed REFRLD        
WHERE                                     
 REFRLD.mapJobID = @intJobID                                    
 AND        
 REFRLD.mapJobRunDate=@dteRunDate                                  
                                
                      
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR                                     
                                                      
                         
   /*************************************************************************                                    
 Move FML data into the DataIOFMLRefLeavePeriodClassification table                                    
*************************************************************************/                                     
             
SET  @varLogMsg = 'Move FML data into the DataIOFMLRefLeavePeriodClassification table'                           
                                    
INSERT INTO         
 DataIOFMLRefLeavePeriodClassification                           
(        
  [mapJobID]        
 ,[mapJobRunLogID]        
 ,[mapDirectionFlag]        
 ,[mapSystemID]        
 ,[mapClientID]        
 ,[mapRecordType]        
 ,[mapActionCode]        
 ,[mapErrorCode]        
 ,[ClassificationID]     
 ,[ShortDescription]     
 ,[LongDescription]     
 ,[FMLACoverageIndicatorCode]    
 ,[OtherCoverageIndicatorCode]     
 ,[STDCoverageIndicatorCode]     
 ,[StatusProtectionsIndicatorCode]     
 ,[WorkersCompensationIndicatorCode]     
 ,[MaintainedByMethodCode]     
 ,[ActiveIndicatorCode]     
 ,[CreateRecordUserId]     
 ,[UpdateRecordUserId]    
 ,[CreateDate]    
 ,[UpdateDate]    
        
                 
)        
        
SELECT          
  @intJobID                  
 ,@intJobRunLogID        
 ,@intDirectionFlag                  
 ,@intSystemID                  
 ,@intClientID                  
 ,NULL                  
 ,NULL                  
 ,NULL        
 ,REFCLS.[ClassificationID]     
 ,REFCLS.[ShortDescription]     
 ,REFCLS.[LongDescription]    
 ,REFCLS.[FMLACoverageIndicatorCode]    
 ,REFCLS.[OtherCoverageIndicatorCode]    
 ,REFCLS.[STDCoverageIndicatorCode]     
 ,REFCLS.[StatusProtectionsIndicatorCode]     
 ,REFCLS.[WorkersCompensationIndicatorCode]     
 ,REFCLS.[MaintainedByMethodCode]     
 ,REFCLS.[ActiveIndicatorCode]     
 ,REFCLS.[CreateRecordUserId]     
 ,REFCLS.[UpdateRecordUserId]     
 ,REFCLS.[CreateDate]    
 ,REFCLS.[UpdateDate]    
FROM         
 FMLRefLeavePeriodClassification  REFCLS       
WHERE                                     
 REFCLS.mapJobID = @intJobID                                    
 AND        
 REFCLS.mapJobRunDate=@dteRunDate                                  
                                
                      
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR                                  
                         
                                          
/*************************************************************************                                    
 Move FML data into the DataIOFMLEmployee table                                    
*************************************************************************/                                     
             
SET  @varLogMsg = 'Move FML data into the DataIOFMLEmployee table'                           
                                    
INSERT INTO         
 DataIOFMLEmployee                                    
(        
[mapJobID]        
,[mapJobRunLogID]        
,[mapDirectionFlag]        
,[mapSystemID]        
,[mapClientID]        
,[mapRecordType]        
,[mapActionCode]        
,[mapErrorCode]        
,[PartyID]        
,[EmployerPartyId]        
,[Prefix]        
,[Suffix]        
,[LastName]        
,[FirstName]        
,[MiddleName]        
,[Gender]        
,[DateOfBirth]        
,[MaritalStatus]        
,[TaxPayerID]        
,[TaxPayerIDType]        
,[PartyIDLocationCode]        
,[EmployeeID]        
,[JobTitle]        
,[OriginalHireDate]        
,[HireDate]        
,[STDCoverageBeginDate]        
,[EconomicHardshipIndicatorCode]        
,[SpouseEmployedBySameEmployerIndicator]        
,[KeyEmployeeIndicator]        
,[ReportGroupId]        
,[EarningsTypeCode]        
,[WeekEarningsAmount]        
,[CreateDate]        
,[UpdateDate]        
        
                 
)        
        
SELECT  DISTINCT        
 @intJobID                  
 ,@intJobRunLogID        
 ,@intDirectionFlag                  
 ,@intSystemID                  
 ,@intClientID                  
 ,NULL                  
 ,NULL                  
 ,NULL        
 ,IND.[PartyID]        
 ,IND.[EmployerPartyId]        
 ,IND.[Prefix]        
 ,IND.[Suffix]        
 ,IND.[LastName]        
 ,IND.[FirstName]        
 ,IND.[MiddleName]        
 ,IND.[Gender]        
 ,IND.[DateOfBirth]        
 ,IND.[MaritalStatus]        
 ,TX.TaxPayerID        
 ,TX.TaxPayerIDType        
 ,EMP.[PartyIDLocationCode]        
 ,EMP.[EmployeeID]        
 ,EMP.[JobTitle]        
 ,EMP.[OriginalHireDate]        
 ,EMP.[HireDate]        
 ,EMP.[STDCoverageBeginDate]        
 ,EMP.[EconomicHardshipIndicatorCode]        
 ,EMP.[SpouseEmployedBySameEmployerIndicator]        
 ,EMP.[KeyEmployeeIndicator]        
 ,EMP.[ReportGroupId]        
 ,EMP.[EarningsTypeCode]        
 ,EMP.[WeekEarningsAmount]        
 ,IND.[CreateDate]        
 ,IND.[UpdateDate]        
FROM         
 FMLEmployeeIndividual IND        
LEFT JOIN        
 FMLEmployeeTaxPayer TX ON IND.PartyID = TX.PartyId AND IND.mapJobID=TX.mapJobID  AND TX.mapJobRunDate=@dteRunDate                                  
                       
               
LEFT JOIN        
 FMLEmployeeEmploymentInfo EMP ON IND.PartyID = EMP.PartyId AND IND.mapJobID=EMP.mapJobID  AND EMP.mapJobRunDate=@dteRunDate                   
WHERE                                     
 IND.mapJobID = @intJobID                                    
                  
                                
                      
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR                                     
                                                                       
                         
                            
 /* *************************************************************************                                    
  Move FML data into the DataIOFMLEmployeeAddress table                                    
*************************************************************************/                                     
             
SET  @varLogMsg = 'Move FML data into the DataIOFMLEmployeeAddress table'                           
                                    
INSERT INTO         
 DataIOFMLEmployeeAddress                                    
(        
[mapJobID]        
,[mapJobRunLogID]        
,[mapDirectionFlag]        
,[mapSystemID]        
,[mapClientID]        
,[mapRecordType]        
,[mapActionCode]        
,[mapErrorCode]        
,[PartyID]        
,[EmployerPartyId]        
,[AddressSequenceID]        
,[RevisionID]        
,[AddressType]        
,[AddressBeginDate]        
,[AddressEndDate]        
,[AddressLine1]        
,[AddressLine2]        
,[AddressLine3]        
,[City]        
,[Country]        
,[PostalCode]        
,[SecondaryJurisdictionCode]        
,[SecondaryJurisdictionCodeType]        
,[DefaultIndicatorCode]        
,[CreateDate]        
,[UpdateDate]        
        
                 
)        
        
SELECT  DISTINCT        
 @intJobID                  
 ,@intJobRunLogID        
 ,@intDirectionFlag                 
 ,@intSystemID                  
 ,@intClientID                  
 ,NULL                  
 ,NULL                  
 ,NULL        
 ,AD.[PartyID]        
 ,AD.[EmployerPartyId]        
 ,AD.[AddressSequenceID]        
 ,AD.[RevisionID]        
 ,AD.[AddressType]        
 ,AD.[BeginDate]        
 ,AD.[EndDate]        
 ,AD.[AddressLine1]        
 ,AD.[AddressLine2]        
 ,AD.[AddressLine3]        
 ,AD.[City]        
 ,AD.[Country]        
 ,AD.[PostalCode]        
 ,AD.[SecondaryJurisdictionCode]        
 ,AD.[SecondaryJurisdictionCodeType]        
 ,AD.[DefaultIndicatorCode]        
 ,AD.[CreateDate]        
 ,AD.[UpdateDate]        
FROM         
 FMLEmployeeAddress AD      
          
WHERE                                     
 AD.mapJobID = @intJobID  AND AD.mapJobRunDate=@dteRunDate                                       
                  
                                
                      
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR                                            
                         
                         
                                                            
                   
                                    
END TRY                                    
                                    
BEGIN CATCH                                      
                                      
                                        
      --Get the SP Name from the SysObjects Table                                      
   SELECT @varSPName = Name FROM SysObjects WHERE ID = @@PROCID                                      
                                      
   -- Store the Error Message in the var                                      
   SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)                                      
                                  
   --This will Raise the Error with the SP Name :: Error Message Set Above                                      
   SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')                                      
                               
   /*************************************************************************                                      
    Log Error and Conclude Job Logging to mapDataProcessorMonitor                                      
   *************************************************************************/                                      
   EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0                                      
                                         
                                         
   RAISERROR(@varMessage, 16, 1)                                      
                                      
   END CATCH;                                      
                                    
                                      
--EXEC DBA.StageToDbo         
go
dba.stagetodbo
go
