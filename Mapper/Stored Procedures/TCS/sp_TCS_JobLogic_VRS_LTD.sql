CREATE PROCEDURE [STAGE].sp_TCS_JobLogic_VRS_LTD   
       (                                          
  @intClientID    as int,                                           
  @intJobID      as int,                                        
  @intSystemID  as int,                                        
  @intJobRunLogID  as int,                                        
  @intTestMode    as int,                                          
  @intAuditMode    as int,                                          
  @intTrackChanges as int                                          
       )                                          
                                          
                                          
AS                                          
                                          
   --EXEC DBA.STAGETODBO                                       
/******************************************************************                                          
Purpose : Perform custom job logic for the VRS LTD                                        
                                          
Inputs  :                                           
                                        
Returns :   None                                          
                                          
Authors : Patrick Killalea  03/27/2012                                          
                                          
History:                                            
                                         
Notes:                                          
                                         
*******************************************************************/                                          
                                        
/*                                        
 DECLARE @intClientID  int                                        
 DECLARE @intJobID   int                                        
 DECLARE @intSystemID  int                                        
 DECLARE @intJobRunLogID  int                                        
 DECLARE @intTestMode  int                                        
 DECLARE @intAuditMode  int                                        
 DECLARE @intTrackChanges int                                        
                                        
 SET  @intClientID  = 20019                                        
 SET  @intJobID    = 1993                                        
 SET  @intSystemID  = 3                                        
 SET  @intJobRunLogID  = -1                                        
 SET  @intTestMode   = 1                                        
 SET  @intAuditMode  = 0                                        
 SET  @intTrackChanges = 0                                        
                                         
 EXEC sp_TCS_JobLogic_VRS_LTD @intClientID,                                        
         @intJobID,                                        
         @intSystemID,                                        
         @intJobRunLogID,                                        
         @intTestMode,                                        
         @intAuditMode,                                        
         @intTrackChanges                                        
*/                                        
                                        
                                          
DECLARE @intError   int                                          
DECLARE @varMessage   varchar(2000)                                          
DECLARE @varSPName   varchar(100)                                          
DECLARE @varLogMsg   varchar(255)                                        
                                        
DECLARE @vcRegValue   varchar(255)                                        
DECLARE @intPayFrequency int                                        
DECLARE @dtPayStart   datetime                                          
DECLARE @dtPayEnd   datetime                                          
DECLARE @runDate   datetime                                         
DECLARE @intArchiveLogID int                                        
                                        
                                       
                               
/******************************************************************                                          
  Get RestoreArchiveFromLoadLogID                                          
*******************************************************************/               
SET @varLogMsg = 'Set Run Date'                                           
                                          
EXEC sp_mapGetDBRegValue @intClientID,                                
       @intJobID,                                           
       'RestoreArchiveFromLoadLogID',                                          
       @vcRegValue OUTPUT                                          
                                                 
IF (@vcRegValue IS NULL OR ISNUMERIC(@vcRegValue) = 0)                               
BEGIN                                          
 SET @intArchiveLogID = -1                                          
END                                          
ELSE                                          
BEGIN                                          
 SET @intArchiveLogID = CONVERT(int, @vcRegValue)                                          
END                                          
                                          
SET @vcRegValue = NULL                                          
                                      
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                                           
                                       
                                        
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
 SET @runDate = CAST(GETDATE() AS DATE)                                       
END                                          
ELSE                                          
BEGIN                                          
 SET @runDate = CONVERT(date, @vcRegValue)                                          
END                                          
                                          
SET @vcRegValue = NULL                                          
                                          
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                                           
                                          
                                        
/******************************************************************                                        
  Get Reporting Period Dates                                        
*******************************************************************/                                        
                                         
SET @varLogMsg = 'Get Reporting Period Dates'                                         
                                        
SET @vcRegValue = NULL                                        
                                        
SET @dtPayStart = DATEADD(dd,-(DAY(DATEADD(mm,1,@runDate))-1),DATEADD(mm,-1,@runDate))                                       
SET @dtPayEnd = DATEADD(dd, -DAY(DATEADD(m,1,@runDate)), DATEADD(m,0,@runDate))                                         
                                        
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                                         
                                        
                
 /*********************************************                
 Get the List of Claims to Include on the file               
 **********************************************/                
SET @varLogMsg = 'Get the List of Claims to include on the file '                        
                 
DECLARE @ClaimCompensation as TABLE                
(                
MemberId INT,                
ClaimID INT,                
ClaimStatus VARCHAR(100),                
Earnings FLOAT,                
DisabilityEndDate DATETIME,                
BenefitBeginDate DATETIME,            
RTWDate DATETIME,            
ClosureDate DATETIME,                
Compensation DECIMAL (12,2)                
)                
                 
 INSERT INTO @ClaimCompensation                
 SELECT DISTINCT                                      
   ME.MemberID                                          
  ,LTD.ClaimID                     
  ,M.OCICurrentStatus                
  ,LTD.PlanEarningsAmount                 
  ,CI.DisabilityCertifyEndDate                
  ,DATEADD(DAY,1,ISNULL(LTD.UserEliminationPeriodEndDate, LTD.PlanEliminationPeriodEndDate))                             
  ,CI.FulltimeRTWDate            
  ,CS.ClaimStatusEffectiveDate            
  ,LTD.PlanEarningsAmount                               
FROM DataIOClaim C                                     
 INNER JOIN DataIOLTDClaimCoverage LTD                                        
  ON C.mapJobID = LTD.mapJobID                                        
  AND C.ClaimID = LTD.ClaimID                                           
 INNER JOIN DataIOClaimantInfo CI                                        
  ON C.mapJobID = CI.mapJobID                                        
  AND C.ClaimID = CI.ClaimID                                         
 INNER JOIN DataIOClaimStatus CS                                                    
  ON C.ClaimID = CS.ClaimID                                                    
  AND C.mapJobID = CS.mapJobID                                                 
 INNER JOIN carOCIBASClaimStatusMapping M                                                    
  ON M.BASEventCode = CS.ClaimStatusEventCode                                                    
  AND M.BASTypeCode = CS.ClaimStatusTypeCode                                           
  AND M.BASReasonCode = CS.ClaimStatusReasonCode                                        
 INNER JOIN DataIOMember ME                                        
  ON C.MemberID = ME.MemberID                                                    
  AND C.mapJobID = ME.mapJobID                                   
                                  
WHERE C.mapJobID = @intjobID                                           
AND DATEADD(DAY,1,ISNULL(LTD.UserEliminationPeriodEndDate, LTD.PlanEliminationPeriodEndDate)) < @dtPayEnd                                  
AND CI.DisabilityCertifyEndDate > @dtPayStart              
AND ((M.OCICurrentStatus='Open') OR (M.OCICurrentStatus='Closed' AND CS.ClaimStatusEffectiveDate   >  @dtPayStart))              
AND M.OCIStatusReason<> 'Marked Up In Error'              
          
            
                 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg           
                                       
                                  
                                 
                  
 /****************************************************************************               
 Update the Compensation Amount for each claim - Cursors are the fastest option                           
 *****************************************************************************/                
SET @varLogMsg = 'Update the Compensation Amount for each Claim  '                                        
                   
DECLARE @ClaimID int                
DECLARE @Comp float                
DECLARE @Percent float                
DECLARE @BenefitBeginDate DATETIME                
                
DECLARE CRS1 CURSOR                
    FOR SELECT  ClaimID,Earnings,BenefitBeginDate FROM @ClaimCompensation                
                    
OPEN CRS1                
FETCH NEXT FROM CRS1 INTO @ClaimID,@Comp,@BenefitBeginDate                
                
WHILE @@FETCH_STATUS = 0                
  BEGIN                
                
   DECLARE CRS2 CURSOR                
    FOR SELECT  VSDPLTDBenPercentage FROM carVRSCompensationPercentage WHERE DATEADD(YEAR,1,@BenefitBeginDate)<= '01/01/' + [Year] order by [Year] DESC                
    OPEN CRS2                
    FETCH NEXT FROM CRS2 INTO @Percent                
                
    WHILE @@FETCH_STATUS = 0                
    BEGIN                
    SET @Comp = @Comp / (@Percent / 100 +1)                
                     
    FETCH NEXT FROM CRS2 INTO @Percent                
                    
   END                
   CLOSE CRS2                
   DEALLOCATE CRS2                
                   
                   
                   
   DECLARE CRS3 CURSOR                
    FOR SELECT  CreditCompBenPercentage FROM carVRSCompensationPercentage WHERE DATEADD(YEAR,1,@BenefitBeginDate)<= '01/01/' + [Year] order by [Year] DESC                
    OPEN CRS3                
    FETCH NEXT FROM CRS3 INTO @Percent                
                
    WHILE @@FETCH_STATUS = 0                
    BEGIN                
     SET @Comp = @Comp * (@Percent / 100 +1)                
                     
    FETCH NEXT FROM CRS3 INTO @Percent                
            
   END                
   CLOSE CRS3                
   DEALLOCATE CRS3                
                   
   UPDATE @ClaimCompensation SET Compensation = @Comp *100 WHERE ClaimID=@ClaimID                
                   
 FETCH NEXT FROM CRS1 INTO  @ClaimID,@Comp,@BenefitBeginDate                
END                
                
CLOSE CRS1                
DEALLOCATE CRS1                                  
                                  
                                    
                 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                                  
                                        
/*************************************************************************                                        
  Create 1500 Data Records                                        
*************************************************************************/                                         
                                        
SET @varLogMsg = 'Create 1500 Data Records'                                        
                                        
INSERT INTO DataIOGenericBAS                                         
 ([mapJobID]                                                    
 ,[mapJobRunLogID]                                             
 ,[mapDirectionFlag]                                                    
 ,[mapSystemID]                                                    
 ,[mapClientID]                                                    
 ,[mapRecordType] 
 ,[mapActionCode]                                                    
 ,[mapErrorCode]                      
 ,[KeyField1]                            
 ,[KeyField2]                                                    
 ,[KeyField3]                                                    
 ,[Field1]                                        
 ,[Field2]                                        
 ,[Field3]                                        
 ,[Field4]                                        
 ,[Field5]                                        
 ,[Field6]                                       
 ,[Field7]                                        
 ,[Field8]                                        
 ,[Field9]                                        
 ,[Field10]                                        
 ,[Field11]                                        
 ,[Field12]                                        
 ,[Field13]                                        
 ,[Field14]                                        
 ,[Field15]                                   
 ,[Field16]                                    
 ,[Field17]                                       
 ,[Field18]                                        
 ,[Field19]                                        
 ,[Field20]                                        
 ,[Field21]                                        
 ,[Field22]                                        
 ,[Field23]                  
 ,[Field24]                
 ,[Field25]                
 ,[Field26]                
 ,[Field27]                
 ,[Field28]                
 ,[Field29]                
 ,[Field30]             
 ,[Field31]            
 ,[Field32]            
                
                                        
                                        
)                                   
(SELECT DISTINCT                                      
  @intJobID       -- [mapJobID]                                                    
 ,@intJobRunLogID        -- [mapJobRunLogID]                                                    
 ,0            -- [mapDirectionFlag]                                                    
 ,@intSystemID         -- [mapSystemID]                                 
 ,@intClientID         -- [mapClientID]                                                    
 ,'D'           -- [mapRecordType]                                                    
 ,NULL           -- [mapActionCode]                      
 ,NULL           -- [mapErrorCode]                         
 ,ME.MemberID      -- KeyField1                                       
 ,C.ClaimID      -- KeyField2                                        
 ,'06'        -- KeyField3                                        
 ,'D'           -- Record Type                                        
 ,'30001'           -- Employer Code                                    
 ,CAST(RIGHT(YEAR(@dtPayEnd),2) AS CHAR(2))+RIGHT('0'+CAST(MONTH(@dtPayEnd)AS VARCHAR(10)),2)  -- Payroll Date                                        
 ,REPLACE(ME.SSN,'-','')   -- SSN                                      
 ,UPPER(ME.NameLast)     -- Last Name                                        
 ,UPPER(LEFT(ME.NameFirst,1))   -- First Name                         
 ,'06'    -- Comment Code                 
 ,REPLACE((STR(C.Compensation,7)),' ','0')                
 ,REPLACE((STR(C.Compensation,7)),' ','0')                         
 ,'0000000'   -- Retirement Contributions for Buyback of Service Credit                                      
 ,'12'  -- Number of months/year reported to VRS                                    
 ,'12'  -- Number of months/year under educational contract                                       
 ,NULL  -- Activity Code                                       
 ,'0000000'   -- Health Credit Contribution                                       
 ,'0000000'   -- Health Insurance Credit Creditable Compensation                
 ,'0000000'   -- Retirement Contribution                                    
 ,'0000000'   -- Group Life Contribution                                    
 ,'0000000'   -- VSDP Creditable Comp                                     
 ,'0000000'   -- VSDP Contribution                                    
 ,NULL        -- Filler                                       
 ,'0000000'   -- Optional Life Insurance Premium                   
 ,REPLACE(STR(FLOOR(C.Compensation/100*12),6),' ','0')                                   
 ,NULL        -- Filler                   
 ,C.ClaimStatus                
 ,CONVERT(VARCHAR(10),C.DisabilityEndDate ,112)                
 ,CONVERT(VARCHAR(10),C.BenefitBeginDate ,112)                
 ,ME.NameMiddle                  
 ,ME.GenderCode                
 ,CONVERT(VARCHAR(10),ME.BirthDate ,112)                 
 ,ME.NameFirst              
  ,REPLACE(CONVERT(VARCHAR(10),C.RTWDate ,110),'-','/')  
 ,CASE        
 WHEN (C.ClaimStatus='Closed') THEN REPLACE(CONVERT(VARCHAR(10),C.closuredate ,110),'-','/')       
    ELSE NULL       
  END      
       
                                     
FROM @ClaimCompensation C                                       
 INNER JOIN DataIOMember ME                                 
  ON C.MemberID = ME.MemberID                                                    
  AND ME.mapJobID =@intJobID                           
 )                
                                  
                    
                                  
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                       
                               
                               
 /*************************************************************************                                        
  Create Foreign Claim Records                                        
*************************************************************************/                                         
                                        
SET @varLogMsg = 'Create Foreign Claim Records'                                        
                                        
INSERT INTO DataIOGenericBAS                                  
 ([mapJobID]                                                    
 ,[mapJobRunLogID]                                             
 ,[mapDirectionFlag]                                                    
 ,[mapSystemID]                                                    
 ,[mapClientID]                                                    
 ,[mapRecordType]                                                    
 ,[mapActionCode]                                                    
 ,[mapErrorCode]                      
 ,[KeyField1]                            
 ,[KeyField2]                                                    
 ,[KeyField3]                                                    
 ,[Field1]                                        
 ,[Field2]                                        
 ,[Field3]                                        
 ,[Field4]                                        
 ,[Field5]                                        
 ,[Field6]                                        
 ,[Field7]                                        
 ,[Field8]                                        
 ,[Field9]                                        
             
                                        
                                        
)                                                    
(SELECT DISTINCT                                      
  @intJobID       -- [mapJobID]                                                    
 ,@intJobRunLogID        -- [mapJobRunLogID]                                                    
 ,0            -- [mapDirectionFlag]                                                    
 ,@intSystemID         -- [mapSystemID]                                 
 ,@intClientID         -- [mapClientID]                                                    
 ,'02'           -- [mapRecordType]                                                    
 ,NULL           -- [mapActionCode]                                                    
 ,NULL           -- [mapErrorCode]                         
 ,ME.MemberID      -- KeyField1                                       
 ,C.ClaimID      -- KeyField2                                        
 ,'02'        -- KeyField3                                        
 ,'B'           -- Record Type                                        
 ,'30001'           -- Employer Code                                    
 ,CAST(RIGHT(YEAR(@dtPayEnd),2) AS CHAR(2))+RIGHT('0'+CAST(MONTH(@dtPayEnd)AS VARCHAR(10)),2)  -- Payroll Date                                         
 ,REPLACE(ME.SSN,'-','')   -- SSN                                      
 ,NULL                                  
,'02'    -- Comment Code                 
 ,ME.Address3         
,CASE WHEN ME.[State]='FC' THEN ME.City ELSE NULL END        
,NULL                 
                                     
FROM @ClaimCompensation C                                       
 INNER JOIN DataIOMember ME                                 
  ON C.MemberID = ME.MemberID                                                    
  AND ME.mapJobID =@intJobID         
  WHERE (LEN(ME.Address3)>0 OR ME.[State]='FC')                          
 )                
                                  
                    
                                    
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                                 
                               
                               
                   
/*************************************************************************                                        
  Create Control Header Record                                        
*************************************************************************/                                
                  
                  
--SET @varLogMsg = 'Create Control Header Record'                                        
                                        
                                                      
--INSERT INTO DataIOGenericBAS                              
--  ([mapDataChangeDate],                               
-- [mapJobID],                               
-- [mapJobRunLogID],                               
-- [mapDirectionFlag],                               
-- [mapSystemID],                               
-- [mapClientID],               
-- [mapRecordType],                               
-- [KeyField1],                               
-- [KeyField2],                               
-- [KeyField3],                               
-- [Field1],                               
-- [Field2],                               
-- [Field3],                               
-- [Field4],                               
-- [Field5],                               
-- [Field6],                               
-- [Field7],                               
-- [Field8],                               
-- [Field9],                               
-- [Field10],                               
-- [Field11],                               
-- [Field12],                               
-- [Field13],                               
-- [Field14],                  
-- [Field15]                             
--)                              
--(SELECT DISTINCT                                 
-- getDate(),                                 
-- @intJobID,                                 
-- @intJobRunLogID,                                
-- '0',                                 
-- @intSystemID,                                 
-- @intClientID,                
-- '1',                                 
-- 'Header',                                 
-- 'Header',                                 
-- 'Header',                                 
-- '1',                                 
-- '30001',                                 
-- CAST(RIGHT(YEAR(@dtPayEnd),2) AS CHAR(2))+RIGHT('0'+CAST(MONTH(@dtPayEnd)AS VARCHAR(10)),2),  -- Payroll Date                                   
-- RIGHT('00000000000' + (SELECT CAST(SUM(ISNULL(CAST(Field8 AS BIGINT),0)) AS VARCHAR) FROM DataIOGenericBAS where mapJobID = @intJobID and mapRecordType = 'D'),11),                                  
-- RIGHT( '00000000000' + (SELECT CAST(SUM(ISNULL(CAST(Field8 AS BIGINT),0)) AS VARCHAR) FROM DataIOGenericBAS where mapJobID = @intJobID and mapRecordType = 'D'),11),                                
-- '00000000000',                     
-- REPLACE((STR((SELECT COUNT(*) FROM DataIOGenericBAS where mapJobID = @intJobID and mapRecordType = 'D'),7)),' ','0'),                    
-- '00000000000',                                 
-- '00000000000',                                 
-- '00000000000',                                 
-- '0000000',                       
-- '0000000',                                 
-- '0000000',                                 
-- '0000000',                  
-- NULL                                
--)                
                                      
--EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                                       
                                   
                    
                    
/******************************************************************                             
 Update the File Name                                      
*******************************************************************/                                                 
SET @varLogMsg = 'Update the File Name based on the Payroll Pay Date'                                                 
                                           
UPDATE                                     
 mapFileCreator                                     
SET                                     
 [FILENAME] = CAST(RIGHT(YEAR(@dtPayEnd),2) AS CHAR(2))+RIGHT('0'+CAST(MONTH(@dtPayEnd)AS VARCHAR(10)),2)                                     
WHERE                                    
 mapJobsID=@intJobID                                    
                                    
                                            
SET @varLogMsg =  @varLogMsg                                     
                                             
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                            
                    
                    
                    
                    
                    
                    
                    
                    
                    
                    
                    
                    
                                        
RETURN                                          
                                          
ERRORHANDLER:                                          
  --Get the SP Name                                        
SELECT @varSPName = OBJECT_NAME(@@PROCID)


                                        
 -- Store the Error Message in the var                                        
 SELECT @varMessage =                                         
  CASE @intError                                        
   WHEN 1 THEN 'Error: There was a problem with ' + @varLogMsg + '.'                                        
   ELSE 'General Error at ' + Cast(@intError as varchar)                                        
  END                         
                                        
 --This will Raise the Error with the SP Name :: Error Message Set Above                              
 SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')                                        
                                         
 /*************************************************************************                                        
  Log Error and Conclude Job Logging to mapDataProcessorMonitor                                        
 *************************************************************************/                                        
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0, 0                                        
                                         
                                         
 RAISERROR(@varMessage, 16, 1)                                        
                                        
 RETURN 

go
dba.stagetodbo
go
