CREATE PROCEDURE stage.sp_JobLogic_Costco_Payroll_AbleTo_STD_231  
(  
 @intClientID  as int,  
 @intJobID  as int,  
 @intSystemID  as int,  
 @intJobRunLogID  as int,  
 @intTestMode  as int,  
 @intAuditMode  as int,  
 @intTrackChanges as int  
)  
  
AS  
  
/******************************************************************  
Purpose :  
  
Returns : None  
  
Authors : Larry Huse 6/1/17 - QC #207455
     
History : 

Notes :  
  
*******************************************************************/  

DECLARE @varMessage VARCHAR(255)                        
DECLARE @varSPName VARCHAR(50)                        
                        
DECLARE @varStoredProc VARCHAR(200)                        
DECLARE @varLogMsg  VARCHAR(500)                        
DECLARE @nDetailRecordCount INT                        
DECLARE @vcRegValue VARCHAR(255)                    
                     
DECLARE @dteCurrentDate DATETIME                      
declare @dteCurrentDateString varchar(10)
DECLARE @dteBeginDate DATETIME         
declare @dteBeginDateString varchar(10)             
DECLARE @dteEndDate DATETIME           
declare @dteEndDateString varchar(10)       

declare @PayGroup varchar(3)    
declare @UrgentRunString varchar(1)
declare @UrgentRun bit

  
BEGIN TRY  
  
SET @varSPName = object_name(@@procid)    
  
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
 SET @dteCurrentDateString = CONVERT(varchar(10), GetDate(), 110)       
 set @dteCurrentDate = convert(datetime,@dteCurrentDateString)
END                        
ELSE                        
BEGIN                        
 SET @dteCurrentDateString = CONVERT(varchar(10), @vcRegValue, 110)                         
 set @dteCurrentDate = convert(datetime,@dteCurrentDateString)
END                        

set @varLogMsg = @varLogMsg + ' ' + @dteCurrentDateString

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                         

SET @vcRegValue = NULL                        
                        
SET @varLogMsg = 'Set PayGroup'                         

                      
EXEC sp_mapGetDBRegValue @intClientID,                   
       @intJobID,                   
       'PayGroup',                  
       @vcRegValue OUTPUT                  

                        
if (@vcRegValue is null)
begin
	select @PayGroup = '001'
end                   
else
	begin
		select @PayGroup = @vcRegValue
	end

set @varLogMsg = @varLogMsg + ' ' + @PayGroup

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                         

SET @vcRegValue = NULL                        
          
                        
SET @varLogMsg = 'Set Custom Job Begin Date'                         

                      
EXEC sp_mapGetDBRegValue @intClientID,                   
       @intJobID,                   
       'CustomJobBeginDate',                  
       @vcRegValue OUTPUT                  

IF (@vcRegValue IS NULL OR ISDATE(@vcRegValue) = 0)                  
BEGIN                  
	SET @dteBeginDate =   DATEADD(Day,-11,@dteCurrentDate)   
	set @dteBeginDateString = convert(varchar(10),@dteBeginDate,101)
END                  
ELSE                  
BEGIN                  
 SET @dteBeginDateString = CONVERT(varchar(10), @vcRegValue, 101)                   
 set @dteBeginDate = convert(datetime,@dteBeginDateString)
END                  
                  
SET @vcRegValue = NULL    

set @varLogMsg = @varLogMsg + ' ' + @dteBeginDateString


EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                         
                        

SET @vcRegValue = NULL                        
                        
SET @varLogMsg = 'Set Custom Job End Date'                         

                      
EXEC sp_mapGetDBRegValue @intClientID,                   
       @intJobID,                   
       'CustomJobEndDate',                  
       @vcRegValue OUTPUT                  

IF (@vcRegValue IS NULL OR ISDATE(@vcRegValue) = 0)                  
BEGIN                  
	SET @dteEndDate =   DATEADD(Day,-5,@dteCurrentDate)                      
	set @dteEndDateString = convert(varchar(10),@dteEndDate,101)
END                  
ELSE                  
BEGIN                  
	SET @dteEndDateString = CONVERT(varchar(10), @vcRegValue, 101)                   
	set @dteEndDate = convert(datetime,@dteEndDateString,101)
END                  
                  
SET @vcRegValue = NULL    

set @varLogMsg = @varLogMsg + ' ' + @dteEndDateString

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                         
                    
                      
/******************************************************************                        
  Header Record Mapping                        
*******************************************************************/                        
Set @varLogMsg = 'Header Record Mapping'                         
                      
                      
                       
                      
INSERT INTO DataIOGeneric_231           
(                      
 mapJobID,                      
 mapJobRunLogID,                      
 mapDirectionFlag,                      
 mapSystemID,                      
 mapClientID,                      
 mapRecordType,                      
 mapActionCode,                      
 mapErrorCode,              
 KeyField1,                      
 KeyField2,                      
 KeyField3,                      
 Field1,                      
 Field2,                      
 Field3,                      
 Field4                      
)                      
SELECT DISTINCT                        
 @intJobID,               -- mapJobID                        
 @intJobRunLogID,             -- mapJobRunLogID                        
 0,                 -- mapDirectionFlag                        
 @intSystemID,              -- mapSystemID                        
 @intClientID,              -- mapClientID                        
 'H',                -- mapRecordType                        
 NULL,    -- mapActionCode                        
 NULL,                -- mapErrorCode                        
 'H',                -- KeyField1                        
 'H',                -- KeyField2                        
 'H',                -- KeyField3                      
 'H',                -- RecordType                      
 REPLACE(CONVERT(varchar(10), @dteCurrentDate, 110),'-',''),    -- Create Date                      
 REPLACE(CONVERT(varchar(10), @dteBeginDate, 110),'-',''),   -- Reporting Begin Date                      
 REPLACE(CONVERT(varchar(10), @dteEndDate, 110),'-','')    -- Reporting End Date                      
                        
                      
                      
Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                         
                      
/******************************************************************                        
  Detail Record Mapping                        
*******************************************************************/                        
                         
SET @varLogMsg = 'Detail Record Mapping';                      

 
 
INSERT INTO  DataIOGeneric_231                       
(                      
 mapJobID,                      
 mapJobRunLogID,                      
 mapDirectionFlag,                      
 mapSystemID,                      
 mapClientID,                      
 mapRecordType,                      
 KeyField1,                      
 KeyField2,                      
 KeyField3,                      
 Field1,                      
 Field2,                      
 Field3,                      
 Field4,                      
Field5,                      
 Field6,                      
 Field7,                      
 Field8,                      
 Field9,                      
 Field10,                      
 Field11,                      
 Field12,                      
 Field13,                      
 Field14,                      
 Field15,
 Field16,
 Field17
)                        
SELECT DISTINCT                      
 @intJobID,                                -- mapJobID                        
 @intJobRunLogID,                              -- mapJobRunLogID                        
 0,                                  -- mapDirectionFlag                        
 @intSystemID,                               -- mapSystemID                        
 @intClientID,                               -- mapClientID                        
 'D',                                 -- mapRecordType                        
 CP.ClaimID,                               -- KeyField1                        
 CP.ClaimID,                               -- KeyField2                        
  case
	when len(ltrim(rtrim(CLI.EmployeeID))) = 0
		then R8.EmployeeIdentifier
	else
		ltrim(rtrim(CLI.EmployeeID))
 end ,       -- KeyField3                      
 'D',           -- Field1 -- RecordType                      
 REPLACE(CONVERT(varchar(10), MEM.BirthDate, 110),'-','/'), -- Field2
 MEM.GenderCode, -- Field3
 convert(varchar(15),ltrim(rtrim(MEM.NameFirst))), -- field4 -- First Name
 convert(varchar(25),ltrim(rtrim(MEM.NameLast))), -- field5 -- Last Name
ltrim(rtrim(MEM.Zip)), -- Field6
ltrim(rtrim(MEM.Address1)), -- Field7
ltrim(rtrim(MEM.City)), -- Field8
ltrim(rtrim(MEM.State)), -- field9
ltrim(rtrim(CPN.AreaCode)) + '-' + ltrim(rtrim(CPN.TelephoneNumber)), -- Field10
null, -- Field11
 REPLACE(CONVERT(varchar(10), dateadd(dd,1,isnull(STD.UserEliminationPeriodEndDate, STD.PlanEliminationPeriodEndDate)),110),'-','/'), -- Field12
 REPLACE(CONVERT(varchar(10), CI.LastWorkDate, 110),'-','/'),                 -- Field13   -- DateLastWorked     
CD.PrimaryDiagnosisCode, -- Field14
LTRIM(RTRIM(CCS.NameFirst)), -- Field15
LTRIM(RTRIM(CCS.NameLast)), -- Field16
LTRIM(RTRIM(MEM.SSN)) -- Field17


 FROM                 
 DataIOClaim_231 CP                 
 LEFT JOIN DataIOMember_231 MEM                      
  ON  CP.MemberID = MEM.MemberID AND MEM.mapJobID =@intJobID                
 INNER JOIN  DataIOClaimantInfo_231 CI                        
  ON  CP.ClaimID = CI.ClaimID  AND CI.mapJobID=@intJobID   
  inner join DataIOClaimPhoneNumbers_231 CPN
	on CP.ClaimID = CPN.ClaimID and CPN.mapJobID = @intJobID   
		and REPLACE(MEM.SSN,'-','') = REPLACE(CPN.SSN,'-','')                 
INNER JOIN DataIOInsuredClaimInfo_231 CLI
	ON CLI.mapJobID = CP.mapJobID
	AND CLI.ClaimID = CP.ClaimID
 INNER JOIN DataIOIndividualAgreement_231 IA                          
  ON CP.ClaimID = IA.ClaimID   AND IA.mapJobID =@intJobID                       
		--and IA.PayGroupID = @PayGroup		  
 INNER JOIN  DataIOSTDClaimCoverage_231 STD                        
  ON  CP.ClaimID = STD.ClaimID  AND STD.mapJobID =@intJobID                
 INNER JOIN DataIOClaimStatus_231 CS            
  ON CP.ClaimID = CS.ClaimID            
  AND CP.mapJobID = CS.mapJobID        
  inner join DataIOIndividualPlan_231 IP
	on CP.ClaimID = IP.ClaimID
		and CP.mapJobID = IP.mapJobID
	--inner join DataIOClaimPaymentStatus CPS
	--	on CP.ClaimID = CPS.ClaimID
	--		and CP.ClaimPaymentID = CPS.ClaimPaymentID
	--		and CP.mapJobID = CPS.mapJobID
	--		and CPS.ClaimPaymentStatusCode not IN ('SCOM','FCOM')
	--		--and ((@UrgentRun = 0 and CPS.ClaimPaymentStatusCode not IN ('SCOM','FCOM'))
	--		--	or @UrgentRun = 1)
 INNER JOIN carOCIBASClaimStatusMapping M            
  ON M.BASEventCode = CS.ClaimStatusEventCode            
  AND M.BASTypeCode = CS.ClaimStatusTypeCode            
  AND M.BASReasonCode = CS.ClaimStatusReasonCode   
  inner join DataIOClaimDiagnosis_231 CD
	on CD.SourceClaimID = CP.ClaimID
		and CD.mapJobID = CP.mapJobID
		and CD.PrimaryDiagnosisTypeID = 10743 
		and CD.PrimaryDiagnosisCode not like 'f%'         
  --INNER JOIN DataIOClaim CL  
  --  ON  CL.mapJobID = MEM.mapJobID   
  --  AND CL.MemberID = MEM.MemberID   
    left JOIN DataIOMember_231 CCS      
    ON CCS.mapJobID = MEM.mapJobID      
    AND CCS.LoginUserName = CP.UserID 
 LEFT JOIN DataIOTCSDemo_231 ELIG                    
   ON  REPLACE(MEM.SSN,'-','') = ELIG.EmployeeTaxPayerId  AND MEM.mapJobID = ELIG.mapJobID                       
LEFT JOIN dwMapRecord8_231 R8                    
   ON  R8.EmployeeIdentifier = ELIG.EmployeeId  AND R8.mapJobID = ELIG.mapJobID                  
WHERE CP.mapJobId=@intJobID  
                      
SET @nDetailRecordCount=@@ROWCOUNT                      

                      
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                         
                        
                      
/*************************************************************************    
 Detail Record Mapping - 3 - Diagnosis category    
*************************************************************************/    
    
SET  @varLogMsg = 'Detail Record Mapping - 14 - Diagnosis category'    
    
UPDATE D    
SET Field14 = C.DiagnosticCategory     
FROM DataIOGeneric_231 D    
 INNER JOIN carDiagnosticCategoryMap c    
  ON D.Field14 BETWEEN C.BeginCode AND C.EndCode    
WHERE D.mapJobID = @intJobID    
    
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                          
                      
                      
/******************************************************************                        
  Trailer Record Mapping                        
*******************************************************************/                        
Set @varLogMsg = 'Trailer Record Mapping'                         
                      
                      
INSERT INTO DataIOGeneric_231 (                      
 mapJobID,                      
 mapJobRunLogID,                      
 mapDirectionFlag,                      
 mapSystemID,                      
 mapClientID,                      
 mapRecordType,                      
 mapActionCode,                      
 mapErrorCode,                      
 KeyField1,                      
 KeyField2,                      
 KeyField3,                      
 Field1,                      
 Field2)                      
SELECT DISTINCT                        
 @intJobID,          -- mapJobID                        
 @intJobRunLogID,        -- mapJobRunLogID                        
 0,            -- mapDirectionFlag                        
 @intSystemID,         -- mapSystemID                        
 @intClientID,         -- mapClientID                        
 'T',           -- mapRecordType                        
 NULL,           -- mapActionCode                        
 NULL,           -- mapErrorCode                        
 'T',           -- KeyField1                        
 'T',           -- KeyField2       
 'T',           -- KeyField3                      
 'T',           -- RecordType                      
 REPLACE(STR(@nDetailRecordCount, 5), ' ', '0') -- Number of Records                      
                      
                      
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                         
                       
                      
                        
END TRY                      
                        
                      
                      
BEGIN CATCH                       
                      
   --Get the SP Name                      
   SELECT @varSPName = OBJECT_NAME(@@PROCID)                      
                      
   -- Store the Error Message in the var                      
   SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)                      
                         
   --This will Raise the Error with the SP Name :: Error Message Set Above                      
   SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')                      
                         
   /*************************************************************************                      
    Log Error and Conclude Job Logging to mapDataProcessorMonitor                      
   *************************************************************************/                      
   EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0                      
                         
                         
   RAISERROR(@varMessage, 16, 1)                      
                      
END CATCH                      

go
dba.stagetodbo
go
