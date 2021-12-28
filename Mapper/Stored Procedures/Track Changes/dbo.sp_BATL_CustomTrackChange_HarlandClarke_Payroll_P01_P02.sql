Create PROCEDURE stage.sp_BATL_CustomTrackChange_HarlandClarke_Payroll_P01_P02                        
(                        
 @intClientID  as int,                        
 @intJobID   as int,                        
 @intJobRunLogID  as int,                        
 @intTestMode  as int,                        
 @intAuditMode  as int,                        
 @intTrackChanges as int                        
)                        
                        
AS                        
                        
/******************************************************************                        
Purpose :  This SP will perform custom track change logic for Harland Clarke Payroll files                      
                        
Returns : None                        
                        
Authors : Ray Shannon 13/05/2016                      
                        
History :                        
                        
Notes :  QC #205418                      
                    
                        
*******************************************************************/                        
                        
DECLARE @varStoredProc varchar(200)                        
DECLARE @varLogMsg  varchar(500)                        
DECLARE @vcRegValue  varchar(255)                        
DECLARE @varSPName  varchar(200)                        
DECLARE @varMessage  varchar(200)                        
DECLARE @dtRunDate  datetime                        
DECLARE @dtePayrollBeginDate  DATETIME  -- return value not used                                                                              
DECLARE @dtePayrollEndDate    DATETIME  -- return value not used                       
DECLARE @intDaysInJobPeriod as int = 1  -- set to 1 since return values above not used                      
declare @CoverageChangeMinIntervalInDaysString varchar(255)                      
declare @CoverageChangeMinIntervalInDays int                      
declare @CoverageChangeMaxIntervalInDaysString varchar(255)                      
declare @CoverageChangeMaxIntervalInDays int                      
                      
/*                        
 DECLARE @intClientID  int                        
 DECLARE @intJobID   int                        
 DECLARE @intJobRunLogID int                        
 DECLARE @intTestMode  int                        
 DECLARE @intAuditMode  int                        
 DECLARE @intTrackChanges int                        
                        
 SET  @intClientID  = 20023                        
 SET  @intJobID   = 3703                        
 SET  @intJobRunLogID = -1                        
 SET  @intTestMode  = 0                        
 SET  @intAuditMode  = 0                        
 SET  @intTrackChanges = 1                        
*/                        
                        
SET @varStoredProc = 'sp_BATL_CustomTrackChange_HarlandClarke_Payroll'                        
                        
BEGIN TRY                        
                      
IF (@intTrackChanges=1)                        
BEGIN                        
                        
                      
                      
/******************************************************************                        
   Get Run Date                        
*******************************************************************/                        
SET @varLogMsg = 'Get Run Date'                        
                        
                       
EXEC sp_Util_BAS_PayPeriodDates @intClientID,                      
                                @intJobID,                      
                                @intDaysInJobPeriod,  --# of days in period                      
                                0,  -- do not update LastRunDate                      
                                @dtRunDate OUTPUT, 
                                @dtePayrollBeginDate OUTPUT,                       
                                @dtePayrollEndDate OUTPUT           
                                                      
                        
 SELECT @varLogMsg = @varLogMsg + ' - ' + CONVERT(VARCHAR, @dtRunDate, 101)                        
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                        
-- QC 20236 END BLOCK              
                      
-- QC 203960 BEGIN BLOCK                      
 /******************************************************************                      
 Get the CoverageChangeMinIntervalInDays registry value                      
 *******************************************************************/                      
                      
                      
 EXEC sp_mapGetDBRegValue @intClientID,                       
        @intJobID,                       
        'CoverageChangeMinIntervalInDays',                      
        @CoverageChangeMinIntervalInDaysString OUTPUT                      
                      
 select @CoverageChangeMinIntervalInDays = CONVERT(int,@CoverageChangeMinIntervalInDaysString)                      
                      
 set @varLogMsg = 'CoverageChangeMinIntervalInDays is ' + @CoverageChangeMinIntervalInDaysString                      
 Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                      
                      
 /******************************************************************                      
 Get the CoverageChangeMaxIntervalInDays registry value                      
 *******************************************************************/                      
                      
                      
 EXEC sp_mapGetDBRegValue @intClientID,                       
        @intJobID,                       
        'CoverageChangeMaxIntervalInDays',                      
        @CoverageChangeMaxIntervalInDaysString OUTPUT                      
                      
 select @CoverageChangeMaxIntervalInDays = CONVERT(int,@CoverageChangeMaxIntervalInDaysString)                      
                      
 set @varLogMsg = 'CoverageChangeMaxIntervalInDays is ' + @CoverageChangeMaxIntervalInDaysString                      
 Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                      
                      
                      
-- QC 203960 END BLOCK                      
                      
 /******************************************************************                      
 Exclude Future Effective Dates                      
 *******************************************************************/                      
                      
 Set @varLogMsg = 'Exclude Future Effective Dates - TC'                      
                      
 /* lsh 203960 - Changed DateAdd below to use the CoverageChangeMaxIntervalInDays instead of 10 */                      
 Update DI                      
  Set DI.mapErrorCode = 99                      
 From DataIOGenericBSWIFT DI                        
 Where DI.mapJobID = @intJobID                        
 And IsNull (Cast (Field7 As Date),'9999/01/01') > DateAdd(Day,@CoverageChangeMaxIntervalInDays,@dtRunDate)                      
-- And IsNull (Cast (Field7 As Date),'9999/01/01') >= DateAdd(Day,10,@dtRunDate)                      
                      
                      
 Set @varLogMsg = @varLogMsg + ' ' + Cast (@@RowCount As VarChar)                      
 Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                      
                      
             
  /******************************************************************                      
 Update Stop Date, Effective Date and deduction amount fields       
 *******************************************************************/            
                     
 Set @varLogMsg = 'Update Stop Date, Effective Date and deduction amount fields'              
             
 SELECT cal.Field1, cal.Field2, cal.Field3 INTO #tmpCal              
 FROM mapJobDataConfigDetail cd                   
 Inner Join mapJobDataConfig cal                
  On cal.mapJobid = cd.mapJobId              
  AND cal.mapJobDataConfigDetailId = cd.mapJobDataConfigDetailId                 
  And cal.ActiveConfiguration = 1              
 WHERE cd.mapJobID = @intJobID                
  And cd.DisplayName = 'Payroll Calendar Dates'                    
                      
                       
 /* begin of QC204798 logic change block*/                      
 UPDATE DI                        
 SET DI.Field8 = CONVERT(VARCHAR(20),CAST (#tmpCal.Field3 as DATE),101)                     
        ,DI.Field7 = CONVERT(VARCHAR(20),MC.CoverageChangeDate,101)                      
         ,DI.Field5 = '0.00'                      
   /* end of QC204798 logic change block*/                      
 FROM DataIOGenericBSWIFT DI                       
 INNER JOIN DataIOMemberCoverage MC                      
  ON DI.Keyfield1 = MC.MemberID                       
  AND DI.KeyField2 = MC.PlanID                      
  AND DI.mapJobID = MC.mapJobID            
 INNER JOIN #tmpCal                  
 --INNER JOIN mapJobDataConfig CAL                  
 -- ON CAL.mapJobDataConfigDetailID in (102,103)                  
 -- AND DI.mapJobID = CAL.mapJobID                  
  --ON GETDATE() BETWEEN #tmpCal.Field1 AND #tmpCal.Field2             
  ON  @dtRunDate BETWEEN #tmpCal.Field1 AND #tmpCal.Field2                        
 WHERE DI.mapJobID = @intJobID                        
  AND convert(datetime, isnull(MC.TerminationDate, '99991231')) < '99991231'                        
                      
 Set @varLogMsg = @varLogMsg + Cast (@@RowCount As VarChar)             
                      
 Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg              
             
             
   /******************************************************************                      
 Update action code field.                     
 *******************************************************************/            
                     
                      
 Set @varLogMsg = 'Update action code field.'                      
                        
   /* begin of QC204798 logic change block*/                      
 UPDATE DI                        
 SET DI.Field9 = convert(varchar(20),case                      
   when DI.mapActionCode = 'N'                     
   --OR AIO.MapErrorCode = '99'                    
    then 'A'                      
   when MC.TerminationDate is not null                       
    and MC.TerminationDate <> '12/31/9999'                      
    then 'D'                      
 /* end of QC204798 logic change block*/                      
   when DI.mapActionCode = 'T'                      
    then 'D'                      
   else                      
    'C'                      
  end)                      
 FROM DataIOGenericBSWIFT DI                    
 LEFT JOIN ArchiveDataIOGenericbSwift AIO                      
 ON DI.KeyField1 = AIO.KeyField1                      
 AND DI.KeyField2 = AIO.KeyField2                      
 AND DI.KeyField3 = AIO.KeyField3                      
 AND DI.Field4 = AIO.Field4                       
 INNER JOIN DataIOMemberCoverage MC                      
 ON DI.Keyfield1 = MC.MemberID                       
 AND DI.KeyField2 = MC.PlanID                      
 AND DI.mapJobID = MC.mapJobID                      
 WHERE DI.mapJobID = @intJobID                        
                      
                       
 Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg               
             
                    
 /******************************************************************                      
 Update Stop Date, Effective Date and deduction amount fields when record does not exist in MemberCoverage                    
 *******************************************************************/                     
               
 Set @varLogMsg = 'Update Stop Date, Effective Date, deduction amount and Action code fields when record does not exist in MemberCoverage'                      
                      
 /* A PlanCode value of -1 is assigned by bSwift when a subscriber no longer has coverage.                      
 Thus, the plan codes in the DataIOGenericBSwift table will not match the record in the                      
 DataIOMemberCoverage table.                     
                      
 We are confirming that if that is the case and the record does not exist in member                      
 coverage table and the mapActionCode = 'T', then we are going to assume a termination and assign the fields accordingly */                      
                       
 --UPDATE DI                        
 --SET DI.Field8 = CONVERT(VARCHAR(20),CAST (CAL.Field3 as DATE),101)                      
 --       ,DI.Field7 = CONVERT(VARCHAR(20),@dtRunDate,101)                      
 --        ,DI.Field5 = '0.00'                      
 --        ,DI.Field9 = 'D'                      
                      
 --FROM DataIOGenericBSWIFT DI                  
 --    inner join mapJobDataConfig CAL                  
 --on CAL.mapJobDataConfigDetailID in (102,103)                  
 -- and DI.mapJobID = CAL.mapJobID                  
 -- AND GETDATE() BETWEEN CONVERT(VARCHAR(20),CAST (CAL.Field1 as DATE),101)AND CONVERT(VARCHAR(20),CAST (CAL.Field2 as DATE),101)                      
 --where DI.mapJobID = @intJobID                        
 --and DI.MapActionCode = 'T'                      
 --and not exists (select *                  
 -- from DataIOMemberCoverage MC                         
 --    where DI.Keyfield1 = MC.MemberID                       
 --     AND DI.KeyField2 = MC.PlanID                      
 --     AND DI.mapJobID = MC.mapJobID)              
               
 --SELECT cal.Field1, cal.Field2, cal.Field3 INTO #tmpCal              
 --FROM mapJobDataConfigDetail cd                   
 --Inner Join mapJobDataConfig cal                
 --  On cal.mapJobid = cd.mapJobId              
 --  AND cal.mapJobDataConfigDetailId = cd.mapJobDataConfigDetailId                 
 --  And cal.ActiveConfiguration = 1              
 --  WHERE cd.mapJobID = @intJobID                
 --  And cd.DisplayName = 'Payroll Calendar Dates'                
               
               
               
 UPDATE DI                        
 SET DI.Field8 =  CONVERT(VARCHAR(20),CAST (CAL.Field3 as DATE),101)                       
        ,DI.Field7 = CONVERT(VARCHAR(20),GETDATE(),101)                      
         ,DI.Field5 = '0.00'                      
         ,DI.Field9 = 'D'                      
 FROM DataIOGenericBSWIFT DI              
  Inner Join #tmpCal CAL            
  --ON GETDATE() BETWEEN #tmpCal.Field1 AND #tmpCal.Field2              
 --ON @dtRunDate BETWEEN  CONVERT(VARCHAR(20),CAST (CAL.Field1 as DATETIME),101) AND CONVERT(VARCHAR(20),CAST (CAL.Field2 as DATETIME),101)                 
 ON  @dtRunDate BETWEEN CAL.Field1 AND CAL.Field2            
  where DI.mapJobID = @intJobID                         
 and DI.MapActionCode = 'T'                   
 and not exists (select *                  
  from DataIOMemberCoverage MC                         
     where DI.Keyfield1 = MC.MemberID                       
      AND DI.KeyField2 = MC.PlanID                      
      AND DI.mapJobID = MC.mapJobID)                
                    
 Set @varLogMsg = @varLogMsg + ' ' + Cast (@@RowCount As VarChar)                      
                      
 Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                      
                      
                         
 SET @varLogMsg = 'Set Action Code if previous archived record was error 99 and current record error NULL'                        
                        
 --UPDATE DIO                        
 --SET mapActionCode = 'C99'                      
 --FROM DataIOGenericbSwift DIO                       
 -- INNER JOIN ArchiveDataIOGenericbSwift AIO                      
 --  ON DIO.KeyField1 = AIO.KeyField1                      
 --  AND DIO.KeyField2 = AIO.KeyField2                      
 --  AND DIO.KeyField3 = AIO.KeyField3                      
 --  AND DIO.Field4 = AIO.Field4                      
 --WHERE DIO.mapJobID = @intJobID                        
 --  AND DIO.mapRecordType = 'D'                      
 --  AND AIO.mapErrorCode = '99'                      
 --  AND DIO.mapErrorCode IS NULL  
     
     
    UPDATE DIO                        
 SET mapActionCode = 'C99', Field9 ='A'                      
 FROM DataIOGenericbSwift DIO                       
  INNER JOIN ArchiveDataIOGenericbSwift AIO                      
   ON DIO.KeyField1 = AIO.KeyField1                      
   AND DIO.KeyField2 = AIO.KeyField2                      
   AND DIO.KeyField3 = AIO.KeyField3                      
   AND DIO.Field4 = AIO.Field4                      
 WHERE DIO.mapJobID = @intJobID                        
   AND DIO.mapRecordType = 'D'                      
   AND AIO.mapErrorCode = '99'    
   AND isnull(DIO.mapActionCode,'') <> 'T'                     
   AND DIO.mapErrorCode IS NULL                         
                        
 SET @varLogMsg = @varLogMsg + ' (' + CONVERT(VARCHAR, @@ROWCOUNT) + ' rows)'                        
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                        
                         
/*                         
 SET @varLogMsg = 'Set StopDate if current record is termed and previous record was not.'                        
                        
 UPDATE DIO                        
 SET Field8 = CONVERT(VARCHAR(20),@dtRunDate,101)                      
 FROM DataIOGenericbSwift DIO                       
  INNER JOIN ArchiveDataIOGenericbSwift AIO                      
   ON DIO.KeyField1 = AIO.KeyField1                      
   AND DIO.KeyField2 = AIO.KeyField2                      
   AND DIO.KeyField3 = AIO.KeyField3                      
   AND DIO.Field4 = AIO.Field4                      
 WHERE DIO.mapJobID = @intJobID                        
   AND DIO.mapRecordType = 'D'                      
   AND DIO.mapActionCode = 'T'                      
   AND ISNULL(AIO.mapActionCode,'') != 'T'                      
                      
                        
 SET @varLogMsg = @varLogMsg + ' (' + CONVERT(VARCHAR, @@ROWCOUNT) + ' rows)'                        
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                        
*/               
              
/******************************************************************                        
 Exclude Zero Deduction Amounts                        
 *******************************************************************/                        
                        
 Set @varLogMsg = 'Exclude Zero Deduction Amounts for new A records'                        
                        
 Update DI                        
  Set DI.mapErrorCode = 99                        
 From DataIOGenericBSWIFT DI                          
 Where DI.mapJobID = @intJobID                          
 AND IsNull (Cast (Field5 as varChar),'0.00') = '0.00'                  
 AND DI.Field9 in ('A','C')                       
                        
 Set @varLogMsg = @varLogMsg + ' ' + Cast (@@RowCount As VarChar)                     
 Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                         
                      
END                        
                        
END TRY                        
BEGIN CATCH                        
   --Get the SP Name                        
   SELECT @varSPName = OBJECT_NAME(@@PROCID)                        
                        
   -- Store the Error Message in the var                        
   SELECT @varMessage = ERROR_MESSAGE()                        
                        
   --This will Raise the Error with the SP Name :: Error Message Set Above                        
   SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')                        
                        
   /*************************************************************************                        
 Log Error and Conclude Job Logging to mapDataProcessorMonitor                        
    *************************************************************************/                        
   EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0                        
                        
   RAISERROR(@varMessage, 16, 1)                     
END CATCH;     


go
dba.stagetodbo
go
