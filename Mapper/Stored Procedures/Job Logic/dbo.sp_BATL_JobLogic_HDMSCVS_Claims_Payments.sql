Create PROCEDURE stage.[sp_BATL_JobLogic_HDMSCVS_Claims_Payments]
(            
 @intClientID  as int,            
 @intJobID   as int,            
 @intSystemID  as int,            
 @intJobRunLogID  as int,            
 @intTestMode  as int,            
 @intAuditMode  as int,            
 @intTrackChanges as int            
)            
            
AS            
            
/******************************************************************            
Purpose : This Proc will run job logic for standard claims & payments            
            
Inputs  : ClientID            
          JobID            
          TestMode            
          AuditMode            
          TrackChanges            
         
Returns :  None            
Authors : Larry Huse - 4/15/2020      
History :                 
Notes :   
          
DECLARE @intClientID int            
DECLARE @intJobID int            
DECLARE @intJobRunLogID int            
DECLARE @intTestMode int            
DECLARE @intAuditMode int            
DECLARE @intTrackChanges int            
DECLARE @intSystemID int            
            
SET @intClientID = 22059            
SET @intJobID = 3335            
SET @intJobRunLogID = -1            
SET @intTestMode = 1            
SET @intAuditMode = 0            
SET @intTrackChanges = 0            
SEt @intSystemID = 3            
            
exec sp_BATL_JobLogic_Standard_Truven_Novelis_Claims_Payments
              @intClientID,            
              @intJobID,            
              @intSystemID,            
              @intJobRunLogID,            
              @intTestMode,            
              @intAuditMode,            
              @intTrackChanges            
            
*******************************************************************/            
            
DECLARE @intError   int            
DECLARE @varMessage   varchar(255)            
DECLARE @varSPName   varchar(50)            
            
DECLARE @varStoredProc  varchar(200)            
DECLARE @varLogMsg   varchar(500)            
DECLARE @vcRegValue   varchar(255)            
DECLARE @intPayFrequency int            
DECLARE @dtPayStart   datetime            
DECLARE @dtPayEnd   datetime            
DECLARE @runDate   datetime          

declare @ClaimReceivedStartDateString varchar(255)
declare @ClaimReceivedStartDate datetime

declare @ASOClaimReceivedStartDateString varchar(255)
declare @ASOClaimReceivedStartDate datetime
		 
declare @FirstFileTransferDate datetime   
declare @ASOPolicyID varchar(255)
declare @FullyInsuredPolicyID varchar(255)
DECLARE @historicFile bit 
DECLARE @BlankDiagnosisFields bit      
declare @SplitFiles bit     
declare @ForceICDVersionTo9 bit
declare @BlankPayDiagnosisFieldsOnly bit
            
SET @varStoredProc = object_name(@@procid)            
            
/******************************************************************            
  Set Run Date            
*******************************************************************/            
SET @varLogMsg = 'Set Run Date'            
            
EXEC sp_mapGetDBRegValue @intClientID, @intJobID, 'JobRunDate', @vcRegValue OUTPUT            
            
IF (@vcRegValue IS NULL OR ISDATE(@vcRegValue) = 0)            
	BEGIN            
		SET @runDate = GetDate()            
	END            
ELSE            
	BEGIN            
		SET @runDate = CONVERT(datetime, @vcRegValue)            
	END            
        
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg            
            
IF @@ERROR != 0            
 BEGIN            
  SET @intError = 1            
  GOTO ERRORHANDLER            
 END       
 
/******************************************************************            
  Set ClaimReceived Date            
*******************************************************************/            
SET @varLogMsg = 'Set Claim Received Start Date'            
            
EXEC sp_mapGetDBRegValue @intClientID, @intJobID, 'ClaimReceivedStartDate', @vcRegValue OUTPUT            
            
IF (@vcRegValue IS NULL OR ISDATE(@vcRegValue) = 0)            
	BEGIN            
		SET @ClaimReceivedStartDate = GetDate()        
	END            
ELSE            
	BEGIN            
		SET @ClaimReceivedStartDate = CONVERT(datetime, @vcRegValue)            
	END        

Select @varLogMsg = @varLogMsg + convert(varchar(10),' = ') + convert(varchar(50),@ClaimReceivedStartDate,101)    
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg            
            
IF @@ERROR != 0            
 BEGIN            
  SET @intError = 1            
  GOTO ERRORHANDLER            
 END         
      
/******************************************************************            
  Set FirstFileTransferDate 
*******************************************************************/            
SET @varLogMsg = 'Set First File Transfer Date'            
            
EXEC sp_mapGetDBRegValue @intClientID, @intJobID, 'FirstFileTransferDate', @vcRegValue OUTPUT            
            
IF (@vcRegValue IS NULL OR ISDATE(@vcRegValue) = 0)            
	BEGIN            
		SET @FirstFileTransferDate = GetDate()        
	END            
ELSE            
	BEGIN            
		SET @FirstFileTransferDate = CONVERT(datetime, @vcRegValue)            
	END        

select @varLogMsg = @varLogMsg + convert(varchar(10),' = ') + convert(varchar(50),@FirstFileTransferDate,101)             
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg            
            
IF @@ERROR != 0            
 BEGIN            
  SET @intError = 1            
  GOTO ERRORHANDLER            
 END         
       	  
/******************************************************************            
  Set ASOClaimReceived Date            
*******************************************************************/            
SET @varLogMsg = 'Set ASO Claim Received Start Date'            
            
EXEC sp_mapGetDBRegValue @intClientID, @intJobID, 'ASOClaimReceivedStartDate', @vcRegValue OUTPUT            
            
IF (@vcRegValue IS NULL OR ISDATE(@vcRegValue) = 0)            
	BEGIN            
		SET @ASOClaimReceivedStartDate = GetDate()         
	END            
ELSE            
	BEGIN            
		SET @ASOClaimReceivedStartDate = CONVERT(datetime, @vcRegValue)            
	END        

select @varLogMsg = @varLogMsg + convert(varchar(10),' = ') + convert(varchar(50),@ASOClaimReceivedStartDate,101)                
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg            

/******************************************************************            
  Set ASOPolicyID 
*******************************************************************/            
SET @varLogMsg = 'Set ASOPolicyID'            
            
EXEC sp_mapGetDBRegValue @intClientID, @intJobID, 'ASOPolicyID', @vcRegValue OUTPUT            
            
IF (@vcRegValue IS NULL)           
	BEGIN				 
		SET @ASOPolicyID = '00000000'         
	END            
	ELSE            
	BEGIN            
		SET @ASOPolicyID = @vcRegValue
	END        

Select @varLogMsg = @varLogMsg + convert(varchar(10),' = ') + @ASOPolicyID           
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg            
            
IF @@ERROR != 0            
 BEGIN            
  SET @intError = 1            
  GOTO ERRORHANDLER            
 END         


DECLARE @AttributeASOIDsXML AS XML    
SET @AttributeASOIDsXML = CAST('<root><x>' + REPLACE(@ASOPolicyID,',','</x><x>') + '</x></root>' AS XML) ;    

create table #ASOPolicyIDs    
( PlanID  varchar(20) )    

insert into #ASOPolicyIDs    
SELECT root.x.value('.', 'varchar(20)') AS PlanID    
FROM @AttributeASOIDsXML.nodes('(/root/x)') as root(x)    
 
/******************************************************************            
  Set FullyInsuredPolicyID 
*******************************************************************/            
SET @varLogMsg = 'Set FullyInsuredPolicyID'            
            
EXEC sp_mapGetDBRegValue @intClientID, @intJobID, 'FullyInsuredPolicyID', @vcRegValue OUTPUT            
            
IF (@vcRegValue IS NULL)
BEGIN            
 SET @FullyInsuredPolicyID = '00000000'          
END            
ELSE            
BEGIN            
 SET @FullyInsuredPolicyID = @vcRegValue
END        

select @varLogMsg = @varLogMsg + convert(varchar(10),' = ') + @FullyInsuredPolicyID
            
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg            
            
IF @@ERROR != 0            
 BEGIN            
  SET @intError = 1            
  GOTO ERRORHANDLER            
 END     

	  
DECLARE @AttributeIDsXML AS XML    
    
SET @AttributeIDsXML = CAST('<root><x>' + REPLACE(@FullyInsuredPolicyID,',','</x><x>') + '</x></root>' AS XML) ;    
    
create table #FullyInsuredPolicyIDs    
( PlanID  varchar(20) )    
    
insert into #FullyInsuredPolicyIDs    
SELECT root.x.value('.', 'varchar(20)') AS PlanID    
FROM @AttributeIDsXML.nodes('(/root/x)') as root(x)    
	        
/******************************************************************            
  Get History Flag            
*******************************************************************/            
SET @varLogMsg = 'Get History Flag'            
            
EXEC sp_mapGetDBRegValue @intClientID, @intJobID, 'HistoricFile', @vcRegValue OUTPUT            
            
IF (@vcRegValue IS NULL OR ISNUMERIC(@vcRegValue) = 0)            
BEGIN            
 SET @historicFile = 0            
END            
ELSE            
BEGIN            
 IF(CONVERT(int, @vcRegValue) > 0)            
  SET @historicFile = 1            
 ELSE            
  SET @historicFile = 0            
END            
            
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg            
            
IF @@ERROR != 0            
 BEGIN     
  SET @intError = 1            
  GOTO ERRORHANDLER            
 END       
 
 /******************************************************************            
  Get ForceICDVersionTo9 Flag            
*******************************************************************/            
SET @varLogMsg = 'Get ForceICDVersionTo9 Flag'            
            
EXEC sp_mapGetDBRegValue @intClientID, @intJobID, 'ForceICDVersionTo9', @vcRegValue OUTPUT            
            
IF (@vcRegValue IS NULL OR ISNUMERIC(@vcRegValue) = 0)            
BEGIN            
 SET @ForceICDVersionTo9 = 0            
END            
ELSE            
BEGIN            
 IF(CONVERT(int, @vcRegValue) > 0)            
  SET @ForceICDVersionTo9 = 1            
 ELSE            
  SET @ForceICDVersionTo9 = 0            
END            
            
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg            
            
IF @@ERROR != 0            
 BEGIN     
  SET @intError = 1            
  GOTO ERRORHANDLER            
 END         
    

 /******************************************************************            
  Get BlankPayDiagnosisFieldsOnly Flag            
*******************************************************************/            
SET @varLogMsg = 'Get BlankPayDiagnosisFieldsOnly Flag'            
            
EXEC sp_mapGetDBRegValue @intClientID, @intJobID, 'BlankPayDiagnosisFieldsOnly', @vcRegValue OUTPUT            
            
IF (@vcRegValue IS NULL OR ISNUMERIC(@vcRegValue) = 0)            
BEGIN            
 SET @BlankPayDiagnosisFieldsOnly = 0            
END            
ELSE            
BEGIN            
 IF(CONVERT(int, @vcRegValue) > 0)            
  SET @BlankPayDiagnosisFieldsOnly = 1            
 ELSE            
  SET @BlankPayDiagnosisFieldsOnly = 0            
END            
            
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg            
            
IF @@ERROR != 0            
 BEGIN     
  SET @intError = 1            
  GOTO ERRORHANDLER            
 END    

/******************************************************************            
  Get Split Files Flag            
*******************************************************************/            
SET @varLogMsg = 'Get Split Files Flag'            
            
EXEC sp_mapGetDBRegValue @intClientID, @intJobID, 'SplitFiles', @vcRegValue OUTPUT            
            
IF (@vcRegValue IS NULL OR ISNUMERIC(@vcRegValue) = 0)            
BEGIN            
 SET @SplitFiles = 0            
END            
ELSE            
BEGIN            
 IF(CONVERT(int, @vcRegValue) > 0)            
  SET @SplitFiles = 1            
 ELSE            
  SET @SplitFiles = 0            
END            
            
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg            
            
IF @@ERROR != 0            
 BEGIN     
  SET @intError = 1            
  GOTO ERRORHANDLER            
 END        	
	      
		  
/******************************************************************            
  Get History Flag            
*******************************************************************/            
SET @varLogMsg = 'Get BlankDiagnosisFields Flag'            
            
EXEC sp_mapGetDBRegValue @intClientID, @intJobID, 'BlankDiagnosisFields', @vcRegValue OUTPUT            
            
IF (@vcRegValue IS NULL OR ISNUMERIC(@vcRegValue) = 0)            
BEGIN            
 SET @BlankDiagnosisFields = 0            
END            
ELSE            
BEGIN            
 IF(CONVERT(int, @vcRegValue) > 0)            
  SET @BlankDiagnosisFields = 1            
 ELSE            
  SET @BlankDiagnosisFields = 0            
END            

SET @varLogMsg = @varLogMsg + ': ' + cast(@BlankDiagnosisFields as Varchar)
            
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg            
            
IF @@ERROR != 0            
 BEGIN     
  SET @intError = 1            
  GOTO ERRORHANDLER            
 END   
   
/******************************************************************            
  Get CPPaymentsFrequency Registry Value            
*******************************************************************/            
            
SET @varLogMsg = 'Get CPPaymentsFrequency Registry Value'            
            
EXEC sp_mapGetDBRegValue @intClientID, @intJobID, 'CPPaymentsFrequency', @vcRegValue OUTPUT            
            

IF (ISNUMERIC(@vcRegValue) = 1)            
BEGIN            
 SET @intPayFrequency = CONVERT(int, @vcRegValue)            
           
 IF (@intPayFrequency = 5) --Monthly            
 BEGIN            
  SET @dtPayStart = DATEADD(MONTH, DATEDIFF(MONTH, 0, @runDate) - 1,0)            
  SET @dtPayEnd = DATEADD(MONTH, DATEDIFF(MONTH, 0, @runDate),0)            
  SET @dtPayEnd = DATEADD(ms, -2, @dtPayEnd)            
 END            
 ELSE IF (@intPayFrequency = 7) --Quarterly            
 BEGIN            
  SET @dtPayStart = DATEADD(QUARTER, DATEDIFF(QUARTER, 0, @runDate) - 1,0)            
  SET @dtPayEnd = DATEADD(QUARTER, DATEDIFF(QUARTER, 0, @runDate),0)            
  SET @dtPayEnd = DATEADD(ms, -2, @dtPayEnd)            
 END            
 ELSE IF (@intPayFrequency = 10) --Semi Annual            
 BEGIN            
  SET @dtPayStart = DATEADD(MONTH, DATEDIFF(MONTH, 0, @runDate) - 6,0)            
  SET @dtPayEnd = DATEADD(MONTH, DATEDIFF(MONTH, 0, @runDate),0)            
  SET @dtPayEnd = DATEADD(ms, -2, @dtPayEnd)            
 END            
 ELSE IF (@intPayFrequency = 9) --Annual            
 BEGIN            
  SET @dtPayStart = DATEADD(DAY, DATEDIFF(DAY, 0, @runDate) - 365,0)            
  SET @dtPayEnd = DATEADD(DAY, DATEDIFF(DAY, 0, @runDate),0)            
  SET @dtPayEnd = DATEADD(DAY, -1, @dtPayEnd)         
 END          
 ELSE            
 BEGIN            
  SET @varLogMsg = 'Error - Expecting 5,7,10 or 9 as the value for the CPPaymentsFrequency Job Registry Key'            
  EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg            
  RAISERROR(@varLogMsg, 16, 1)            
 RETURN            
 END            
END            
ELSE            
BEGIN            
  SET @varLogMsg = 'Error - Expecting numeric value for the CPPaymentsFrequency Job Registry Key'            
  EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg            
  RAISERROR(@varLogMsg, 16, 1)            
  RETURN            
END            
            
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg            
  
If @historicFile = 1 
Begin

	Select * 
	into #StartDates 
	From (
	Select cast(Value as DateTime) as StartDate From mapJobsRegistry Where mapJobsId = @intJobID And KeyValue = 'ASOClaimReceivedStartDate' Union
	Select cast(Value as DateTime) as StartDate From mapJobsRegistry Where mapJobsId = @intJobID And KeyValue = 'SIClaimReceivedStartDate'  Union
	Select cast(Value as DateTime) as StartDate From mapJobsRegistry Where mapJobsId = @intJobID And KeyValue = 'FIClaimReceivedStartDate'  Union
	Select cast(Value as DateTime) as StartDate From mapJobsRegistry Where mapJobsId = @intJobID And KeyValue = 'ClaimReceivedStartDate' 
	) T 

	Set @dtPayStart = (Select Min(StartDate) as StartDate From  #StartDates)
	Set @dtPayEnd = (Select DateAdd(ms,-10, cast(isNull(Value, Cast(GetDAte() as Date))as DateTime)) as EndDate From mapJobsRegistry Where mapJobsId = @intJobID And KeyValue = 'JobRunDate')
	
	Drop table #StartDates

End           

IF @@ERROR != 0            
 BEGIN            
  SET @intError = 1            
  GOTO ERRORHANDLER            
 END            
            
/******************************************************************
  Claim Record Mapping
*******************************************************************/

SET @varLogMsg = 'Claim Record Mapping - 1'

CREATE TABLE #DataIOGenericBAS(
	[mapJobID] int ,
	[mapRecordType] [varchar](10) NULL,
	[mapActionCode] [varchar](10) NULL,
	[mapErrorCode] [int] NULL,
	[KeyField1] [varchar](255) NULL,
	[KeyField2] [varchar](255) NULL,
	[KeyField3] [varchar](255) NULL,
	[Field1] [varchar](255) NULL,
	[Field2] [varchar](255) NULL,
	[Field3] [varchar](255) NULL,
	[Field4] [varchar](255) NULL,
	[Field5] [varchar](255) NULL,
	[Field6] [varchar](255) NULL,
	[Field7] [varchar](255) NULL,
	[Field8] [varchar](255) NULL,
	[Field9] [varchar](255) NULL,
	[Field10] [varchar](255) NULL,
	[Field11] [varchar](255) NULL,
	[Field12] [varchar](255) NULL,
	[Field13] [varchar](255) NULL,
	[Field14] [varchar](255) NULL,
	[Field15] [varchar](255) NULL,
	[Field16] [varchar](255) NULL,
	[Field17] [varchar](255) NULL,
	[Field18] [varchar](255) NULL,
	[Field19] [varchar](255) NULL,
	[Field20] [varchar](255) NULL,
	[Field21] [varchar](255) NULL,
	[Field22] [varchar](255) NULL,
	[Field23] [varchar](255) NULL,
	[Field24] [varchar](255) NULL,
	[Field25] [varchar](255) NULL,
	[Field26] [varchar](255) NULL,
	[Field27] [varchar](255) NULL,
	[Field28] [varchar](255) NULL,
	[Field29] [varchar](255) NULL,
	[Field30] [varchar](255) NULL,
	[Field31] [varchar](255) NULL,
	[Field32] [varchar](255) NULL,
	[Field33] [varchar](255) NULL,
	[Field34] [varchar](255) NULL,
	[Field35] [varchar](255) NULL,
	[Field36] [varchar](255) NULL,
	[Field37] [varchar](255) NULL,
	[Field38] [varchar](255) NULL,
	[Field39] [varchar](255) NULL,
	[Field40] [varchar](255) NULL,
	[Field41] [varchar](255) NULL,
	[Field42] [varchar](255) NULL,
	[Field43] [varchar](255) NULL,
	[Field44] [varchar](255) NULL,
	[Field45] [varchar](255) NULL,
	[Field46] [varchar](255) NULL,
	[Field47] [varchar](255) NULL,
	[Field60] [varchar](255) NULL,
	[Field70] varchar(255) null,
	[Field71] varchar(255) null
)
	 

insert into #DataIOGenericBAS
	([mapJobID]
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
	,[Field33]
	,[Field34]
	,[Field35]
	,[Field36]
	,[Field37]
	,[Field38]
	,[Field39]
	,[Field40]
	,[Field41]
	,[Field42]
	,[Field43]
	,[Field44]
	,[Field45]
	,[Field46]
	,[Field47]
	,[Field70])

SELECT @intJobID
	,'CLM'															-- [mapRecordType]
	,NULL															-- [mapActionCode]
	,NULL															-- [mapErrorCode]

	,C.SubscriberID													-- [KeyField1]
	,C.ClaimID														-- [KeyField2]
	,IA.DivisionID													-- [KeyField3]
	,CASE															-- Claimant Name
		WHEN LEN(RTRIM(ME.NameMiddle)) > 0 THEN RTRIM(ME.NameFirst) + ' ' + RTRIM(ME.NameMiddle) + ' ' + RTRIM(ME.NameLast)
		ELSE RTRIM(ME.NameFirst) + ' ' + RTRIM(ME.NameLast)
	 END
	,REPLACE(ME.SSN,'-','')											-- SSN
	,IA.PolicyID													-- Policy Number
	,IA.DivisionID													-- Division
	,LEFT(ME.Zip, 5)												-- Zip
	,CASE															-- Claim Number
		WHEN LEN(C.SourceSystemClaimID) > 9 THEN SUBSTRING(C.SourceSystemClaimID, 2, LEN(C.SourceSystemClaimID) - 1)
		ELSE REPLACE(STR(C.SourceSystemClaimID, 9), ' ','0')
	 END
	,CASE															-- Type of Benefit
		WHEN C.AdminAreaCode = 'SIL' THEN 'SILTD'
		WHEN C.AdminAreaCode = 'SIS' THEN 'SISTD'
		ELSE C.AdminAreaCode
	 END
	,NULL															-- Claim Value
	,ME.GenderCode													-- Gender
	,CONVERT(VARCHAR(10), ME.BirthDate, 101)						-- Date of Birth
	,NULL															-- Date of Hire
	,RTRIM(CCS.NameLast) + ', ' + RTRIM(CCS.NameFirst)				-- Customer Care Specialist
	,CONVERT(VARCHAR(10), CLI.DisabilityBeginDate, 101)				-- Disability Date
	,CONVERT(VARCHAR(10), CLI.LastWorkDate, 101)					-- Date Last Worked
	,CONVERT(VARCHAR(10), C.ClaimReceiveDate, 101)					-- Claim Received Date
	,NULL															-- Last Payment Date
	,M.OCICurrentStatus												-- Current Status
	,NULL															-- Current Status Date
	,M.OCIStatusReason												-- Status Reason
	,NULL															-- Division - Name
	,NULL															-- Filler
	,NULL															-- Commence Date
	,CONVERT(VARCHAR(10), CLI.DisabilityCertifyEndDate, 101)		-- Approved-thru Date
    ,CONVERT(VARCHAR(10), CLI.ClaimResolutionExpectedDate, 101)     -- Estimated Return to Work Date 
	,CLI.OccupationRelatedCode										-- Work Related
	,CLI.WorkLevelCode												-- Work Type
	,CONVERT(VARCHAR(10), CLI.FullTimeRTWDate, 101)					-- Date returned to work full duty
	,CONVERT(VARCHAR(10), CLI.PartTimeRTWDate, 101)					-- Date returned to work modified duty
	,ME.State														-- State of Residence
	,NULL															-- Total Offsets
	,NULL															-- SS Offsets
	,'UNM'															-- Source
	,NULL                                                                              -- Total Amount Paid
	,CLI.PrimaryDiagnosisCode										-- Diagnosis Code Primary
	,CLI.SecondaryDiagnosisCode										-- Diagnosis Code Secondary
	,'9'															-- ICD Version Code
	,NULL															-- Calendar Days Absent
	,NULL															-- Work Days Absent		 
	,NULL															-- Case Base Payment
	,RIGHT(REPLICATE('0', 12) + '1', 12)							-- Buy-up Choice
	,NULL															-- State Disability Offset Indicator
	,NULL															-- Retirement Offset Indicator
	,NULL															-- Workers's Compensation Indicator
	,NULL															-- Other Offset Indicator
	,CASE WHEN M.BASReasonCode = 'Recur' THEN 'Y' END				-- Relapse Indicator	 
	,NULL															-- Filler Field 
	,'D'															-- Record Type	
	,CONVERT(VARCHAR(10), C.ClaimReceiveDate, 101)     

FROM DataIOClaim C
	INNER JOIN DataIOIndividualAgreement IA
		ON C.ClaimID = IA.ClaimID
		AND C.mapJobID = IA.mapJobID
	INNER JOIN DataIOMember ME
		ON C.SubscriberID = ME.SubscriberID
		AND C.mapJobID = ME.mapJobID
	INNER JOIN DataIOClaimantInfo CLI
		ON C.ClaimID = CLI.ClaimID
		AND C.mapJobID = CLI.mapJobID
	INNER JOIN DataIOClaimStatus CS
		ON C.ClaimID = CS.ClaimID
		AND C.mapJobID = CS.mapJobID
	INNER JOIN carOCIBASClaimStatusMapping M
		ON M.BASEventCode = CS.ClaimStatusEventCode
		AND M.BASTypeCode = CS.ClaimStatusTypeCode
		AND M.BASReasonCode = CS.ClaimStatusReasonCode
	LEFT JOIN DataIOMember CCS
		ON C.UserID = CCS.LoginUserName
		AND C.mapJobID = CCS.mapJobID
WHERE C.mapJobID = @intJobID
	AND CCS.LoginUserName IS NOT NULL

	
CREATE NONCLUSTERED INDEX ix_DataIOGenericBAS_mapRecordType_KeyField1KeyField2KeyField3
ON #DataIOGenericBAS  ([mapRecordType])
INCLUDE ([KeyField1],[KeyField2],[KeyField3])

CREATE NONCLUSTERED INDEX ix_DataIOGenericBAS_mapRecordType_KeyField2KeyField3
ON #DataIOGenericBAS ([mapRecordType])
INCLUDE ([KeyField2],[KeyField3])

CREATE NONCLUSTERED INDEX ix_DataIOGenericBAS_mapRecordType_Field3Field15
ON #DataIOGenericBAS  ([mapRecordType])
INCLUDE ([Field3],[Field15])

CREATE NONCLUSTERED INDEX ix_DataIOGenericBAS_mapRecordTypemapErrorCode_KeyField2
ON #DataIOGenericBAS  ([mapRecordType],[mapErrorCode])
INCLUDE ([KeyField2])

CREATE NONCLUSTERED INDEX ix_DataIOGenericBAS_mapRecordType_KeyField2
ON #DataIOGenericBAS  ([mapRecordType])
INCLUDE ([KeyField2])

CREATE NONCLUSTERED INDEX ix_DataIOGenericBAS_mapRecordType_mapJobIDField3Field4
ON #DataIOGenericBAS  ([mapRecordType])
INCLUDE ([mapJobId],[Field3],[Field4])

CREATE NONCLUSTERED INDEX ix_DataIOGenericBAS_KeyField2
ON #DataIOGenericBAS  ([KeyField2])

CREATE NONCLUSTERED INDEX ix_DataIOGenericBAS_mapRecordTypeField22_mapJobIDKeyField2
ON #DataIOGenericBAS  ([mapRecordType],[Field22])
INCLUDE ([mapJobID],[KeyField2])

CREATE NONCLUSTERED INDEX ix_dataIOGenericBAS_mapRecordTypeField17Field18_mapJobIDKeyField2
ON #DataIOGenericBAS  ([mapRecordType],[Field17],[Field18])
INCLUDE ([mapJobID],[KeyField2])

CREATE NONCLUSTERED INDEX ix_DataIOGenericBAS_mapRecordTypeField18_mapJobIDKeyField2
ON #DataIOGenericBAS  ([mapRecordType],[Field18])
INCLUDE ([mapJobID],[KeyField2])

CREATE NONCLUSTERED INDEX ix_DataIOGenericBAS_mapRecordTypeField37_KeyField2
ON #DataIOGenericBAS ([mapRecordType],[Field37])
INCLUDE ([KeyField2])

CREATE NONCLUSTERED INDEX ix_DataIOGenericBAS_mapRecordTypeField38_KeyField2
ON #DataIOGenericBAS ([mapRecordType],[Field38])
INCLUDE ([KeyField2])

CREATE NONCLUSTERED INDEX ix_DataIOGenericBAS_mapRecordType_mapErrorcodeField3Field15
ON #DataIOGenericBAS  ([mapRecordType])
INCLUDE ([mapErrorCode],[Field3],[Field15])

CREATE NONCLUSTERED INDEX ix_DataIOGenericBAS_mapJobIDmapRecordType_Field3Field4
ON #DataIOGenericBAS  ([mapJobID],[mapRecordType])
INCLUDE ([Field3],[Field4])


EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

IF @@ERROR != 0
 BEGIN
  SET @intError = 1
  GOTO ERRORHANDLER
 END

/******************************************************************
  Update Diagnosis Codes to ICD10 where present
*******************************************************************/

SET @varLogMsg = 'Update Diagnosis Codes to ICD10 Fields 34-36'

UPDATE DIO
SET   Field34 = CD.PrimaryDiagnosisCode,
      Field35 = CD.SecondaryDiagnosisCode,
      Field36 = case 
                  when CD.PrimaryDiagnosisTypeID = 10742 
                then '9' 
                  when CD.PrimaryDiagnosisTypeID = 10743 
                then '1' 
                end,
      Field60= 'Update Diagnosis Codes to ICD10 where present'
FROM #DataIOGenericBAS DIO
  INNER JOIN DataIOClaimDiagnosis CD
    ON DIO.mapJobID = CD.mapJobID
    AND CD.SourceClaimID = DIO.KeyField2

 EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

/******************************************************************
  Update ICD version code to 9 when registry set
*******************************************************************/


if @ForceICDVersionTo9 = 1
begin
	SET @varLogMsg = 'Update ICD version code to 9 when registry set'
	update DIO
	set Field36 = '9',
      Field60= 'Update ICD version code to 9 when registry set'
	FROM #DataIOGenericBAS DIO
	  INNER JOIN DataIOClaimDiagnosis CD
		ON DIO.mapJobID = CD.mapJobID
		AND CD.SourceClaimID = DIO.KeyField2

	 EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

end


/******************************************************************
  Claim Record Mapping - 2 - Total Offsets
*******************************************************************/

create table #OffsetTotals
(
	ClaimID					int,
	Total					decimal(9,2)
)

insert into #OffsetTotals
SELECT CPD.ClaimID, SUM(CPD.ComponentAmount) as Total
FROM DataIOClaimPaymentDetail CPD
	INNER JOIN basComponentRefTable CRef
		ON CPD.ComponentCode = CRef.ComponentCode
		AND CPD.mapJobID = CRef.mapJobID
WHERE CPD.mapJobID = @intJobID
	AND CRef.ComponentCategoryCode = 'OFF'
	AND CPD.ComponentCode NOT IN ('ERPSS','ERFSS','PSS','FSS','SSR')
GROUP BY CPD.ClaimID


SET @varLogMsg = 'Claim Record Mapping - 2 - Total Offsets'

UPDATE D
SET Field30 = CONVERT(varchar, ISNULL(tmp.Total, 0))
FROM #DataIOGenericBAS D
	INNER JOIN #OffsetTotals tmp
		ON D.KeyField2 = tmp.ClaimID
WHERE D.mapRecordType = 'CLM'

EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

IF @@ERROR != 0
 BEGIN
  SET @intError = 1
  GOTO ERRORHANDLER
 END

/******************************************************************
  Claim Record Mapping - 3 - SS Offsets
*******************************************************************/


create table #SSOffsetTotals
(
	ClaimID					int,
	Total					decimal(9,2)
)

insert into #SSOffsetTotals
SELECT CPD.ClaimID, SUM(CPD.ComponentAmount) as Total
FROM DataIOClaimPaymentDetail CPD
WHERE CPD.mapJobID = @intJobID
	AND CPD.ComponentCode IN ('ERPSS','ERFSS','PSS','FSS','SSR')
GROUP BY CPD.ClaimID


SET @varLogMsg = 'Claim Record Mapping - 3 - SS Offsets'

UPDATE D
SET Field31 = CONVERT(varchar, ISNULL(tmp.Total,0))
FROM #DataIOGenericBAS D
	INNER JOIN #SSOffsetTotals tmp
		ON D.KeyField2 = tmp.ClaimID
WHERE D.mapRecordType = 'CLM'

EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

IF @@ERROR != 0
 BEGIN
  SET @intError = 1
  GOTO ERRORHANDLER
 END

/******************************************************************
  Claim Record Mapping - 4 - Claim Value
*******************************************************************/

SET @varLogMsg = 'Claim Record Mapping - 4 - Claim Value'

create table #ClaimValuesStep1
(
	ClaimID		int ,
	ClaimPaymentID int,
	GrossBenAmt decimal(9,2),
	ClaimPaymentStatusCode  nvarchar(8)
)
insert into #ClaimValuesStep1
SELECT
				CPD.ClaimID,
				CPD.ClaimPaymentID,
				CASE 
					WHEN CPS.ClaimPaymentStatusCode IN ('SCOM','RCOM','RPND') THEN SUM(CPD.ComponentAmount) * -1			
					ELSE SUM(CPD.ComponentAmount)
				END as GrossBenAmt,
				CPS.ClaimPaymentStatusCode	
			FROM DataIOClaimPaymentDetail CPD
				INNER JOIN DataIOClaimPayment CP
					ON CPD.mapJobID = CP.mapJobID
					AND CPD.ClaimID = CP.ClaimID
					AND CPD.ClaimPaymentID = CP.ClaimPaymentID
				INNER JOIN DataIOClaimPaymentStatus CPS
					ON CPD.mapJobId = CPS.mapJobID
					AND CPD.ClaimID = CPS.ClaimID
					AND CPD.ClaimPaymentID = CPS.ClaimPaymentID
					and CPS.ClaimPaymentStatusCode not in ('ESCH','SPND')
				INNER JOIN basComponentRefTable ref
					ON ref.mapJobID = CPD.mapJobID
					AND ref.ComponentCode = CPD.ComponentCode
			WHERE CPD.mapJobID = @intJobID
				AND ComponentCategoryCode in ('BEN','ADD')
				AND CP.PaymentTypeCode <> 'RIS'
			GROUP BY CPD.ClaimID, CPD.ClaimPaymentID, CPS.ClaimPaymentStatusCode

create table #ClaimValuesStep2
(
	ClaimID		int ,
	ClaimPaymentID int,
	OffsetAmt decimal(9,2),
	ClaimPaymentStatusCode  nvarchar(8)
)
insert into #ClaimValuesStep2
SELECT
CPD.ClaimID,
CPD.ClaimPaymentID,
CASE 
	WHEN CPS.ClaimPaymentStatusCode IN ('SCOM','RCOM','RPND') THEN SUM(CPD.ComponentAmount) * -1
	ELSE SUM(CPD.ComponentAmount)
END as OffsetAmt,
CPS.ClaimPaymentStatusCode	
FROM DataIOClaimPaymentDetail CPD		
	INNER JOIN DataIOClaimPayment CP
		ON CPD.mapJobID = CP.mapJobID
		AND CPD.ClaimID = CP.ClaimID
		AND CPD.ClaimPaymentID = CP.ClaimPaymentID
		AND CP.PaymentTypeCode <> 'RIS'
	INNER JOIN DataIOClaimPaymentStatus CPS
		ON CPD.mapJobId = CPS.mapJobID
		AND CPD.ClaimID = CPS.ClaimID
		AND CPD.ClaimPaymentID = CPS.ClaimPaymentID
		and CPS.ClaimPaymentStatusCode not in ('ESCH','SPND')
	INNER JOIN basComponentRefTable ref
		ON ref.mapJobID = CPD.mapJobID
		AND ref.ComponentCode = CPD.ComponentCode
WHERE CPD.mapJobID = @intJobID
	AND (ref.ComponentCategoryCode = 'OFF' OR ref.ComponentCode = 'OVPR')
GROUP BY CPD.ClaimID, CPD.ClaimPaymentID, CPS.ClaimPaymentStatusCode

create table #ClaimValuesStep3
(
	ClaimID		int ,
	ClaimValue decimal(9,2),
)

insert into #ClaimValuesStep3
SELECT ISNULL(GrossBen.ClaimID, Offset.ClaimID) as ClaimID, SUM(ISNULL(GrossBen.GrossBenAmt, 0) + ISNULL(Offset.OffsetAmt, 0)) AS ClaimValue
		FROM	
			#ClaimValuesStep1 GrossBen

			FULL OUTER JOIN
			
			#ClaimValuesStep2 Offset
			
				ON GrossBen.ClaimID = Offset.ClaimID
				AND GrossBen.ClaimPaymentID = Offset.ClaimPaymentID
				AND GrossBen.ClaimPaymentStatusCode = Offset.ClaimPaymentStatusCode
		GROUP BY ISNULL(GrossBen.ClaimID, Offset.ClaimID)

UPDATE D
SET D.Field8 = CONVERT(varchar, CV.ClaimValue)
FROM #DataIOGenericBAS D
	INNER JOIN #ClaimValuesStep3 CV
		ON D.KeyField2 = CV.ClaimID
WHERE D.mapRecordType = 'CLM'

	
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

IF @@ERROR != 0
 BEGIN
  SET @intError = 1
  GOTO ERRORHANDLER
 END

/******************************************************************
  Claim Record Mapping - 5 - Last Payment Date
*******************************************************************/

create table #LastPaymentDates
(
	ClaimID				int ,
	maxTime				datetime
)

insert into #LastPaymentDates
SELECT ClaimID, MAX(ClaimPaymentRecordCreateTimestamp) as maxTime
FROM DataIOClaimPayment
WHERE mapJobID = @intJobID
GROUP BY ClaimID


SET @varLogMsg = 'Claim Record Mapping - 5 - Last Payment Date'

UPDATE D
SET Field16 = CONVERT(VARCHAR(10), mCP.maxTime, 101)
FROM #DataIOGenericBAS D
	INNER JOIN #LastPaymentDates as mCP
		ON mCP.ClaimID = D.KeyField2
WHERE D.mapRecordType = 'CLM'

EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

IF @@ERROR != 0
 BEGIN
  SET @intError = 1
  GOTO ERRORHANDLER
 END

/******************************************************************
  Claim Record Mapping - 7 - Division Name
*******************************************************************/

SET @varLogMsg = 'Claim Record Mapping - 7 - Division Name'

UPDATE D
SET Field20 = RTRIM(PD.FirstDivisionName) + ' ' + RTRIM(PD.SecondDivisionName)
FROM #DataIOGenericBAS D
	INNER JOIN DataIOPolicyDivision PD
		ON D.Field3 = PD.PolicyID
		AND D.Field4 = PD.DivisionID
		AND D.mapJobID = PD.mapJobID
WHERE D.mapRecordType = 'CLM'

EXEC sp_dp_LogDataProcessorState  @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

IF @@ERROR != 0
 BEGIN
  SET @intError = 1
  GOTO ERRORHANDLER
 END

/******************************************************************
  Claim Record Mapping - 8 - Commence Date
*******************************************************************/

SET @varLogMsg = 'Claim Record Mapping - 8 - Commence Date'

UPDATE D
SET Field22 =	CASE
					WHEN STD.UserEliminationPeriodEndDate IS NULL 
					THEN CONVERT(VARCHAR(10), DATEADD(d, 1, STD.PlanEliminationPeriodEndDate), 101)
					ELSE CONVERT(VARCHAR(10), DATEADD(d, 1, STD.UserEliminationPeriodEndDate), 101)
				END
FROM #DataIOGenericBAS D
	INNER JOIN DataIOSTDClaimCoverage STD
		ON D.KeyField2 = STD.ClaimID
		AND D.mapJobID = STD.mapJobID
WHERE D.mapRecordType = 'CLM'
	AND D.Field22 IS NULL

UPDATE D
SET Field22 =	CASE
					WHEN LTD.UserEliminationPeriodEndDate IS NULL
					THEN CONVERT(VARCHAR(10), DATEADD(d, 1, LTD.PlanEliminationPeriodEndDate), 101)
					ELSE CONVERT(VARCHAR(10), DATEADD(d, 1, LTD.UserEliminationPeriodEndDate), 101)
				END
FROM #DataIOGenericBAS D
	INNER JOIN DataIOLTDClaimCoverage LTD
		ON D.KeyField2 = LTD.ClaimID
		AND D.mapJobID = LTD.mapJobID
WHERE D.mapRecordType = 'CLM'
	AND D.Field22 IS NULL

EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

IF @@ERROR != 0
 BEGIN
  SET @intError = 1
  GOTO ERRORHANDLER
 END

/******************************************************************
  Claim Record Mapping - 9 - Total Amount Paid
*******************************************************************/

SET @varLogMsg = 'Claim Record Mapping - 9 - Total Amount Paid'

create table #ClaimPaymentStatusCodes
(
	ClaimID			int,
	ClaimPaymentID	int,
	PaymentStatusRecordCreateTimestamp	datetime,
	ClaimPaymentStatusCode nvarchar(8),
	rnk				int
)

insert into #ClaimPaymentStatusCodes
SELECT ClaimID, 
ClaimPaymentID, 
PaymentStatusRecordCreateTimestamp, 
ClaimPaymentStatusCode, 
RANK() OVER(PARTITION BY ClaimID, ClaimPaymentID ORDER BY PaymentStatusRecordCreateTimestamp DESC) as rnk
FROM DataIOClaimPaymentStatus
WHERE mapJobID = @intJobID


--Create temp table to get latest ClaimPaymentStatusCode
SELECT ClaimID, ClaimPaymentID, ClaimPaymentStatusCode INTO #TmpClms
FROM #ClaimPaymentStatusCodes x
WHERE rnk = 1

CREATE INDEX Idx_TmpClms on #TmpClms (ClaimId, ClaimPaymentId, ClaimPaymentStatusCode)

CREATE NONCLUSTERED INDEX ix_TmpClms_ClaimPaymentStatusCode_ClaimIDClaimPaymentID
ON #TmpClms  ([ClaimPaymentStatusCode])
INCLUDE ([ClaimID],[ClaimPaymentID])

CREATE NONCLUSTERED INDEX ix_TmpClms_ClaimPaymentStatusCode_ClaimPaymentID
ON #TmpClms  ([ClaimPaymentStatusCode])
INCLUDE ([ClaimPaymentID])

--Get an initial total
SELECT CP.ClaimID, SUM(ISNULL(CP.ClaimPaymentAmount, 0)) AS Total INTO #TmpData5
FROM DataIOClaimPayment CP
	INNER JOIN #TmpClms CPS
		ON CP.ClaimID = CPS.ClaimID
		AND CP.ClaimPaymentID = CPS.ClaimPaymentID
WHERE CP.mapJobID = @intJobID
	AND ISNUMERIC(CP.ClaimPaymentAmount) = 1
	AND CPS.ClaimPaymentStatusCode NOT IN ('RCOM','FCOM')

GROUP BY CP.ClaimID

CREATE NONCLUSTERED INDEX ix_TmpData5_ClaimID_Total
ON #TmpData5  ([ClaimID])
INCLUDE ([Total])


--Get total to subtract from initial total
SELECT CP.ClaimID, SUM(ABS(ISNULL(CP.ClaimPaymentAmount, 0))) AS Total INTO #TmpDataComs
FROM DataIOClaimPayment CP
	INNER JOIN #TmpClms CPS
		ON CP.ClaimID = CPS.ClaimID
		AND CP.ClaimPaymentID = CPS.ClaimPaymentID
WHERE CP.mapJobID = @intJobID
	AND ISNUMERIC(CP.ClaimPaymentAmount) = 1
	AND CPS.ClaimPaymentStatusCode IN ('SCOM','FCOM')

GROUP BY CP.ClaimID

--Subtract payments
UPDATE t5
SET Total = ISNULL(t5.Total, 0) - ISNULL(CP.Total, 0)
FROM #TmpData5 t5
	INNER JOIN #TmpDataComs CP
		ON t5.ClaimID = CP.ClaimID

--Map Total Amount Paid to #DataIOGenericBAS
UPDATE D
SET Field33 = Convert(varchar, ISNULL(t5.Total, 0))
FROM #DataIOGenericBAS D
	INNER JOIN #TmpData5 t5
		ON D.KeyField2 = t5.ClaimID
WHERE D.mapRecordType = 'CLM'

DROP TABLE #TmpData5
DROP TABLE #TmpDataComs
DROP TABLE #TmpClms

EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

IF @@ERROR != 0
 BEGIN
  SET @intError = 1
  GOTO ERRORHANDLER
 END

/******************************************************************
  Claim Record Mapping - 10 - Current Status Date
*******************************************************************/

SET @varLogMsg = 'Claim Record Mapping - 10 - Current Status Date'

UPDATE D
SET Field18 = CONVERT(VARCHAR(10), C.ClaimStatusEffectiveDate, 101)
FROM #DataIOGenericBAS D
	INNER JOIN DataIOClaimStatus C
		ON D.KeyField2 = C.ClaimID
		AND D.mapJobID = C.mapJobID
WHERE D.Field18 IS NULL
	AND D.mapRecordType = 'CLM'
	AND D.Field17 IN ('Closed')

UPDATE D
SET Field18 =	CASE 
					WHEN LTD.UserEliminationPeriodEndDate IS NULL 
					THEN CONVERT(VARCHAR(10), DATEADD(d, 1, LTD.PlanEliminationPeriodEndDate), 101)
					ELSE CONVERT(VARCHAR(10), DATEADD(d, 1, LTD.UserEliminationPeriodEndDate), 101)
				END
FROM #DataIOGenericBAS D
	INNER JOIN DataIOLTDClaimCoverage LTD
		ON D.KeyField2 = LTD.ClaimID
		AND D.mapJobID = LTD.mapJobID
WHERE D.Field18 IS NULL
	AND D.mapRecordType = 'CLM'
	AND D.Field17 IN ('Open')

UPDATE D
SET Field18 =	CASE 
					WHEN STD.UserEliminationPeriodEndDate IS NULL 
					THEN CONVERT(VARCHAR(10), DATEADD(d, 1, STD.PlanEliminationPeriodEndDate), 101)
					ELSE CONVERT(VARCHAR(10), DATEADD(d, 1, STD.UserEliminationPeriodEndDate), 101)
				END
FROM #DataIOGenericBAS D
	INNER JOIN DataIOSTDClaimCoverage STD
		ON D.KeyField2 = STD.ClaimID
		AND D.mapJobID = STD.mapJobID
WHERE D.Field18 IS NULL
	AND D.mapRecordType = 'CLM'
	AND D.Field17 IN ('Open')

--3/31
UPDATE D
SET Field18 = CONVERT(VARCHAR(10), C.RowCreateDate, 101)
FROM #DataIOGenericBAS D
	INNER JOIN DataIOClaimStatus C
		ON D.KeyField2 = C.ClaimID
		AND D.mapJobID = C.mapJobID
WHERE D.Field18 IS NULL
	AND D.mapRecordType = 'CLM'

EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

IF @@ERROR != 0
 BEGIN
  SET @intError = 1
  GOTO ERRORHANDLER
 END

/******************************************************************
  Claim Record Mapping - 11 - Case Base Payment
*******************************************************************/

create table #BasePayments
(
	ClaimID				int,
	Amt					decimal(9,2)
)

insert into #BasePayments
SELECT ClaimID, CONVERT(varchar, SUM(ComponentAmount)) as Amt
FROM DataIOClaimPaymentDetail 
WHERE mapJobID = @intJobID
	AND ComponentCode IN ('BB','PBB','RBB','RHBB')
GROUP BY ClaimID


SET @varLogMsg = 'Claim Record Mapping - 11 - Case Base Payment'

UPDATE D
SET Field39 = PD.Amt
FROM #DataIOGenericBAS D
	INNER JOIN #BasePayments PD
		ON D.KeyField2 = PD.ClaimID
WHERE D.mapRecordType = 'CLM'

UPDATE D
SET Field39 = '0'
FROM #DataIOGenericBAS D
WHERE D.mapRecordType = 'CLM'
	AND Field39 IS NULL

EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

IF @@ERROR != 0
 BEGIN
  SET @intError = 1
  GOTO ERRORHANDLER
 END
 
/******************************************************************
  Claim Record Mapping - 12 - State Disability Offset Indicator
*******************************************************************/

create table #OffsetIndicators
(
	ClaimID				int
)

insert into #OffsetIndicators
SELECT DISTINCT ClaimID
FROM DataIOClaimPaymentDetail 
WHERE mapJobID = @intJobID
	AND ComponentCode IN ('SD','ESTSD')



SET @varLogMsg = 'Claim Record Mapping - 12 - State Disability Offset Indicator'

UPDATE D
SET Field41 = 'Y'
FROM #DataIOGenericBAS D
	INNER JOIN #OffsetIndicators PD
		ON D.KeyField2 = PD.ClaimID
WHERE D.mapRecordType = 'CLM'

EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

IF @@ERROR != 0
 BEGIN
  SET @intError = 1
  GOTO ERRORHANDLER
 END
 
/******************************************************************
  Claim Record Mapping - 13 - Retirement Offset Indicator
*******************************************************************/

create table #RetirementOffsetIndicators
(
	ClaimID				int
)

insert into #RetirementOffsetIndicators
SELECT DISTINCT ClaimID
FROM DataIOClaimPaymentDetail 
WHERE mapJobID = @intJobID
	AND ComponentCode IN ('ERRET','RET','RRR','SST','STRS','PR')



SET @varLogMsg = 'Claim Record Mapping - 13 - Retirement Offset Indicator'


UPDATE D
SET Field42 = 'Y'
FROM #DataIOGenericBAS D
	INNER JOIN #RetirementOffsetIndicators PD
		ON D.KeyField2 = PD.ClaimID
WHERE D.mapRecordType = 'CLM'

EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

IF @@ERROR != 0
 BEGIN
  SET @intError = 1
  GOTO ERRORHANDLER
 END

/******************************************************************
  Claim Record Mapping - 14 - Workers Compensation Indicator
*******************************************************************/

create table #WorkersCompOffsetIndicators
(
	ClaimID				int
)

insert into #WorkersCompOffsetIndicators
SELECT DISTINCT ClaimID
FROM DataIOClaimPaymentDetail 
WHERE mapJobID = @intJobID
	AND ComponentCode IN ('WCP','WCT')

SET @varLogMsg = 'Claim Record Mapping - 14 - Workers Compensation Indicator'


UPDATE D
SET Field43 = 'Y'
FROM #DataIOGenericBAS D
	INNER JOIN #WorkersCompOffsetIndicators PD
		ON D.KeyField2 = PD.ClaimID
WHERE D.mapRecordType = 'CLM'

EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

IF @@ERROR != 0
 BEGIN
  SET @intError = 1
  GOTO ERRORHANDLER
 END

/******************************************************************
  Claim Record Mapping - 15 - Calendar Days Absent
*******************************************************************/

SET @varLogMsg = 'Claim Record Mapping - 15 - Calendar Days Absent'


create table #MaxPaymentPeriodEndDates
(
	ClaimID					int ,
	endDt					datetime
)

insert into #MaxPaymentPeriodEndDates
SELECT CP.ClaimID, MAX(CP.PaymentPeriodEndDate) as endDt
				FROM DataIOClaimPayment CP
				WHERE CP.mapJobID = @intJobID
					AND PaymentPeriodEndDate <= @runDate
				GROUP BY CP.ClaimID

--Compute Calendar Days
UPDATE D
SET Field37 = DATEDIFF(
				  DD
				, CASE 
					WHEN Field7 IN ('STD','SISTD') THEN CLI.DisabilityBeginDate
					WHEN Field7 IN ('LTD','SILTD') THEN Field22
				  END				
				, DT.endDt) + 1
FROM #DataIOGenericBAS D
	INNER JOIN #MaxPaymentPeriodEndDates DT
		ON D.KeyField2 = DT.ClaimID
	INNER JOIN DataIOClaimantInfo CLI
		ON D.KeyField2 = CLI.ClaimID
		AND D.mapJobID = CLI.mapJobID	
WHERE D.mapRecordType = 'CLM'


create table #CalendarDaysStep1
(
	ClaimID						int,
	BeginDate					datetime,
	EndDate						datetime,
	CalendarDays				int,
	WorkDays					int
)

insert into #CalendarDaysStep1
SELECT DISTINCT ClaimID, 
			BeginDate, 
			EndDate, 
			DATEDIFF(DD, BeginDate, EndDate) + 1 as CalendarDays ,
			dbo.mapGetBusinessDaysCount(BeginDate, EndDate) as WorkDays
FROM DataIOClaimPaymentDetail
WHERE mapJobID = @intJobID
	AND ComponentCode = 'NPP'
	AND EndDate <= @runDate

create table #CalendarDaysStep2
(
	ClaimID					int,
	CalendarDays			int,
	WorkDays				int
)

insert into #CalendarDaysStep2
select ClaimID,
	sum(CalendarDays),
	sum(WorkDays)
from #CalendarDaysStep1
group by ClaimID


--Subtract NonPayablePeriod Calendar Days
UPDATE D
SET Field37 = CONVERT(INT, Field37) - NPP.CalendarDays
FROM #DataIOGenericBAS D
	INNER JOIN #CalendarDaysStep2 NPP
		ON D.KeyField2 = NPP.ClaimID
WHERE D.mapRecordType = 'CLM'
	AND D.Field37 IS NOT NULL


--Zero out blanks
UPDATE D
SET Field37 = '0'
FROM #DataIOGenericBAS D
WHERE D.mapRecordType = 'CLM'
	AND D.Field37 IS NULL

EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

IF @@ERROR != 0
 BEGIN
  SET @intError = 1
  GOTO ERRORHANDLER
 END

/******************************************************************
  Claim Record Mapping - 16 - Work Days Absent
*******************************************************************/

SET @varLogMsg = 'Claim Record Mapping - 16 - Work Days Absent'

--Compute Work Days
UPDATE D
SET Field38 = dbo.mapGetBusinessDaysCount(
				CASE 
					WHEN Field7 IN ('STD','SISTD') THEN CLI.DisabilityBeginDate
					WHEN Field7 IN ('LTD','SILTD') THEN Field22
				  END, DT.endDt)
FROM #DataIOGenericBAS D
	INNER JOIN #MaxPaymentPeriodEndDates DT
		ON D.KeyField2 = DT.ClaimID
	INNER JOIN DataIOClaimantInfo CLI
		ON D.KeyField2 = CLI.ClaimID
		AND D.mapJobID = CLI.mapJobID	
WHERE D.mapRecordType = 'CLM'



--Subtract NonPayablePeriod Work Days
UPDATE D
SET Field38 = CONVERT(INT, Field38) - NPP.WorkDays
FROM #DataIOGenericBAS D
	INNER JOIN  #CalendarDaysStep2 NPP
		ON D.KeyField2 = NPP.ClaimID
WHERE D.mapRecordType = 'CLM'
	AND D.Field38 IS NOT NULL
	
--Zero out blanks
UPDATE D
SET Field38 = '0'
FROM #DataIOGenericBAS D
WHERE D.mapRecordType = 'CLM'
	AND D.Field38 IS NULL

EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

IF @@ERROR != 0
 BEGIN
  SET @intError = 1
  GOTO ERRORHANDLER
END

/******************************************************************
  Claim Record Mapping - 17 - Hire Date
*******************************************************************/

SET @varLogMsg = 'Claim Record Mapping - 17 - Hire Date'

UPDATE D
SET Field11 = CONVERT(VARCHAR(10), CI.EmployeeHireDate, 101)
FROM #DataIOGenericBAS D
	INNER JOIN DataIOInsuredClaimInfo CI
		ON D.mapJobID = CI.mapJobID
		AND D.KeyField2 = CI.ClaimID
WHERE D.mapRecordType = 'CLM'

EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

IF @@ERROR != 0
 BEGIN
  SET @intError = 1
  GOTO ERRORHANDLER
 END

/******************************************************************
  Claim Record Mapping - 18 - Buy-up Choice
*******************************************************************/

SET @varLogMsg = 'Claim Record Mapping - 18 - Buy-up Choice'

UPDATE D
SET Field40 = RIGHT(REPLICATE('0', 12) + CONVERT(varchar, ISNULL(IP.ChoiceID, 0)), 12)
FROM #DataIOGenericBAS D
	INNER JOIN DataIOIndividualPlan IP
		ON D.mapJobID = IP.mapJobID
		AND D.KeyField2 = IP.ClaimID
WHERE D.mapRecordType = 'CLM'

EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

IF @@ERROR != 0
 BEGIN
  SET @intError = 1
  GOTO ERRORHANDLER
 END

/******************************************************************
  Claim Record Mapping - 19 - Other Offset Indicator
*******************************************************************/

create table #OtherComponentCodeClaims
(
	ClaimID			int
)

insert into #OtherComponentCodeClaims
SELECT DISTINCT ClaimID
FROM DataIOClaimPaymentDetail CPD
INNER JOIN basComponentRefTable CRef
	ON CPD.ComponentCode = CRef.ComponentCode
	AND CPD.mapJobID = CRef.mapJobID
WHERE CPD.mapJobID = @intJobID					
	AND CPD.ComponentCode NOT IN ('SD','ESTSD','ERRET','RET','RRR','SST','STRS','PR','WCP','WCT')
	AND CRef.ComponentCategoryCode = 'OFF'


SET @varLogMsg = 'Claim Record Mapping - 19 - Other Offset Indicator'

UPDATE D
SET Field44 = 'Y'
FROM #DataIOGenericBAS D
	INNER HASH JOIN #OtherComponentCodeClaims PD
		ON D.KeyField2 = PD.ClaimID
WHERE D.mapRecordType = 'CLM'

EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

IF @@ERROR != 0
 BEGIN
  SET @intError = 1
  GOTO ERRORHANDLER
 END

 update D
 set Field71 = year(convert(datetime,Field70))
 from #DataIOGenericBAS D
 where D.mapRecordType = 'CLM'



/******************************************************************            
  Payment Record Mapping            
*******************************************************************/            
            
IF(@historicFile = 0)  
BEGIN           
            
SET @varLogMsg = 'Payment Record Mapping - 1'            
            
INSERT INTO #DataIOGenericBAS            
 ([mapJobID]            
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
 ,[Field70])            
SELECT DISTINCT @intJobID         -- [mapJobID]            
 ,'PAY'             -- [mapRecordType]            
 ,NULL             -- [mapActionCode]            
 ,NULL             -- [mapErrorCode]            
            
 ,CPS.ClaimPaymentStatusCode        -- [KeyField1]            
 ,CP.ClaimID            -- [KeyField2]            
 ,CP.ClaimPaymentID          -- [KeyField3]            
 ,CASE             -- Type of Benefit            
  WHEN C.AdminAreaCode = 'SIL' THEN 'SILTD'            
  WHEN C.AdminAreaCode = 'SIS' THEN 'SISTD'            
  ELSE C.AdminAreaCode            
  END            
 ,M.OCICurrentStatus          -- Current Status            
 ,REPLACE(ME.SSN,'-','')         -- SSN            
 ,CONVERT(VARCHAR(10), ME.BirthDate, 101)    -- Date of Birth            
 ,ME.GenderCode           -- Gender            
 --,NULL -- Filler
 ,CLI.PrimaryDiagnosisCode        -- ICD9 Code            
 ,CASE             -- Claim Number            
  WHEN LEN(C.SourceSystemClaimID) > 9 THEN SUBSTRING(C.SourceSystemClaimID, 2, LEN(C.SourceSystemClaimID) - 1)            
  ELSE REPLACE(STR(C.SourceSystemClaimID, 9), ' ','0')            
  END            
 ,CONVERT(VARCHAR(10), CPS.BatchCycleDate, 101)   -- Paid Date            
 ,CONVERT(VARCHAR(10), CP.PaymentPeriodBeginDate, 101) -- Pay From Date            
 ,CONVERT(VARCHAR(10), CP.PaymentPeriodEndDate, 101)  -- Pay Through Date            
 ,NULL             -- Gross Benefit Amount            
 ,CASE             -- Net Payment Amount            
  WHEN CPS.ClaimPaymentStatusCode IN ('SCOM','RCOM','RPND') THEN CP.ClaimPaymentAmount * -1            
  ELSE CP.ClaimPaymentAmount            
  END            
 ,NULL             -- Other Offsets            
 ,NULL             -- SS Offsets            
 ,'UNM'             -- Source            
 ,NULL             -- Filler            
 ,'D'             -- Record Type            
 ,convert(varchar(10), CPS.BatchCycleDate,101) -- BatchCycleDate       
FROM DataIOClaimPayment CP            
 INNER JOIN DataIOClaim C            
  ON CP.ClaimID = C.ClaimID            
  AND CP.SubscriberID = C.SubscriberID            
  AND CP.mapJobID = C.mapJobID            
 INNER JOIN DataIOClaimPaymentStatus CPS            
  ON CP.ClaimID = CPS.ClaimID            
  AND CP.ClaimPaymentID = CPS.ClaimPaymentID            
  AND CP.SubscriberID = CPS.SubscriberID            
  AND CP.mapJobID = CPS.mapJobID            
  and CPS.ClaimPaymentStatusCode not in ('ESCH','SPND')
 INNER JOIN DataIOMember ME            
  ON CP.SubscriberID = ME.SubscriberID            
  AND CP.mapJobID = ME.mapJobID            
 INNER JOIN DataIOClaimantInfo CLI            
  ON CP.SubscriberID = CLI.SubscriberID            
  AND CP.ClaimID = CLI.ClaimID            
  AND CP.mapJobID = CLI.mapJobID            
 INNER JOIN DataIOClaimStatus CS            
  ON CP.SubscriberID = CS.SubscriberID            
  AND CP.ClaimID = CS.ClaimID   
  AND CP.mapJobID = CS.mapJobID            
 INNER JOIN carOCIBASClaimStatusMapping M            
  ON M.BASEventCode = CS.ClaimStatusEventCode            
  AND M.BASTypeCode = CS.ClaimStatusTypeCode            
  AND M.BASReasonCode = CS.ClaimStatusReasonCode            
WHERE CP.mapJobID = @intJobID            
AND CP.PaymentTypeCode <> 'RIS'
  AND CPS.BatchCycleDate BETWEEN @dtPayStart AND @dtPayEnd  
 and C.ClaimReceiveDate >= @ClaimReceivedStartDate 
 --AND C.ClaimReceiveDate BETWEEN @dtPayStart AND @dtPayEnd         
 --AND CP.BeginRowDate  BETWEEN @dtPayStart AND @dtPayEnd

--DROP TABLE #PayTmp            
            
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg            
            
	IF @@ERROR != 0            
	 BEGIN            
	  SET @intError = 1            
	  GOTO ERRORHANDLER            
	 END     
END            
ELSE            
BEGIN            
            
SET @varLogMsg = 'Payment Record Mapping - 1'            
            
INSERT INTO #DataIOGenericBAS            
 ([mapJobID]            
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
 ,[Field70])            
SELECT DISTINCT @intJobID         -- [mapJobID]            
 ,'PAY'             -- [mapRecordType]            
 ,NULL             -- [mapActionCode]            
 ,NULL  -- [mapErrorCode]            
            
 ,CPS.ClaimPaymentStatusCode        -- [KeyField1]            
 ,CP.ClaimID            -- [KeyField2]            
 ,CP.ClaimPaymentID          -- [KeyField3]            
 ,CASE             -- Type of Benefit            
  WHEN C.AdminAreaCode = 'SIL' THEN 'SILTD'            
  WHEN C.AdminAreaCode = 'SIS' THEN 'SISTD'            
  ELSE C.AdminAreaCode            
  END            
 ,M.OCICurrentStatus						-- Current Status            
 ,REPLACE(ME.SSN,'-','')					-- SSN            
 ,CONVERT(VARCHAR(10), ME.BirthDate, 101)   -- Date of Birth            
 ,ME.GenderCode								-- Gender            
-- ,NULL -- Filler
 ,CLI.PrimaryDiagnosisCode        -- ICD9 Code            
 ,CASE             -- Claim Number            
  WHEN LEN(C.SourceSystemClaimID) > 9 THEN SUBSTRING(C.SourceSystemClaimID, 2, LEN(C.SourceSystemClaimID) - 1)            
  ELSE REPLACE(STR(C.SourceSystemClaimID, 9), ' ','0')            
  END            
 ,CONVERT(VARCHAR(10), CPS.BatchCycleDate, 101)   -- Paid Date            
 ,CONVERT(VARCHAR(10), CP.PaymentPeriodBeginDate, 101) -- Pay From Date            
 ,CONVERT(VARCHAR(10), CP.PaymentPeriodEndDate, 101)  -- Pay Through Date            
 ,NULL             -- Gross Benefit Amount            
 ,CASE             -- Net Payment Amount            
  WHEN CPS.ClaimPaymentStatusCode IN ('SCOM','RCOM','RPND') THEN CP.ClaimPaymentAmount * -1            
  ELSE CP.ClaimPaymentAmount            
  END               
 ,NULL             -- Other Offsets            
 ,NULL             -- SS Offsets            
 ,'UNM'             -- Source            
 ,NULL             -- Filler            
 ,'D'             -- Record Type     
 ,convert(varchar(10), CPS.BatchCycleDate,101) -- BatchCycleDate       
FROM DataIOClaimPayment CP            
 INNER JOIN DataIOClaim C          
  ON CP.ClaimID = C.ClaimID            
  AND CP.SubscriberID = C.SubscriberID            
  AND CP.mapJobID = C.mapJobID            
 INNER JOIN DataIOIndividualAgreement IA            
  ON CP.ClaimID = IA.ClaimID            
  AND CP.SubscriberID = IA.SubscriberID            
  AND CP.mapJobID = IA.mapJobID            
 INNER JOIN mapJobBASPolicy P            
  ON IA.PolicyID = P.basPolicyID            
  AND IA.mapJobID = P.mapJobID            
 INNER JOIN DataIOClaimPaymentStatus CPS            
  ON CP.ClaimID = CPS.ClaimID            
  AND CP.ClaimPaymentID = CPS.ClaimPaymentID            
  AND CP.SubscriberID = CPS.SubscriberID            
  AND CP.mapJobID = CPS.mapJobID            
 INNER JOIN DataIOMember ME            
  ON CP.SubscriberID = ME.SubscriberID            
  AND CP.mapJobID = ME.mapJobID            
 INNER JOIN DataIOClaimantInfo CLI            
  ON CP.SubscriberID = CLI.SubscriberID            
  AND CP.ClaimID = CLI.ClaimID            
  AND CP.mapJobID = CLI.mapJobID            
 INNER JOIN DataIOClaimStatus CS            
  ON CP.SubscriberID = CS.SubscriberID            
  AND CP.ClaimID = CS.ClaimID            
  AND CP.mapJobID = CS.mapJobID            
 INNER JOIN carOCIBASClaimStatusMapping M            
  ON M.BASEventCode = CS.ClaimStatusEventCode            
  AND M.BASTypeCode = CS.ClaimStatusTypeCode            
  AND M.BASReasonCode = CS.ClaimStatusReasonCode            
	left join #FullyInsuredPolicyIDs
		on IA.PolicyID = #FullyInsuredPolicyIDs.PlanID
WHERE CP.mapJobID = @intJobID            
AND CP.PaymentTypeCode <> 'RIS'
  AND CPS.BatchCycleDate BETWEEN ISNULL(p.cpHistoricalDate, '1900-01-01') AND @dtPayEnd       
 and ((C.ClaimReceiveDate BETWEEN @ClaimReceivedStartDate AND @dtPayEnd 
		and #FullyInsuredPolicyIDs.PlanID is null)
	or (C.ClaimReceiveDate >= dateadd(yy,-1,@FirstFileTransferDate)
		and #FullyInsuredPolicyIDs.PlanID is not null))
 
                    
--DROP TABLE #PayTmp            
            
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg            
            
IF @@ERROR != 0            
 BEGIN            
  SET @intError = 1            
  GOTO ERRORHANDLER            
 END            
END            
/******************************************************************            
  Payment Record Mapping - 2 - Gross Benefit Amount            
*******************************************************************/            
            
SET @varLogMsg = 'Payment Record Mapping - 2 - Gross Benefit Amount'            
            
UPDATE D            
SET Field11 = CONVERT(varchar, ISNULL(P.Total, 0))            
FROM #DataIOGenericBAS D            
 INNER JOIN (SELECT CPD.ClaimID, CPD.ClaimPaymentID, CPS.ClaimPaymentStatusCode, SUM(CASE WHEN CPS.ClaimPaymentStatusCode IN ('SCOM','RCOM','RPND') THEN CPD.ComponentAmount * -1 ELSE CPD.ComponentAmount END) as Total             
    FROM DataIOClaimPaymentDetail CPD            
		inner join DataIOClaimPayment CP
			on CPD.ClaimID = CP.ClaimID
				and CPD.ClaimPaymentID = CP.ClaimPaymentID  
				and CPD.mapJobID = CP.mapJobID
				AND CP.PaymentTypeCode <> 'RIS'
     INNER JOIN DataIOClaimPaymentStatus CPS            
      ON CPS.mapJobID = CPD.mapJobID            
      AND CPS.ClaimID = CPD.ClaimID            
      AND CPS.ClaimPaymentID = CPD.ClaimPaymentID            
    WHERE CPD.mapJobID = @intJobID            
     AND CPD.ComponentCode IN ('BB','PBB','RBB','MIN','ALLSRC','MISCAD','OVPR')            
    GROUP BY CPD.ClaimID, CPD.ClaimPaymentID, CPS.ClaimPaymentStatusCode) P            
  ON D.KeyField2 = P.ClaimID            
  AND D.KeyField3 = P.ClaimPaymentID            
  AND D.KeyField1 = P.ClaimPaymentStatusCode            
WHERE D.mapRecordType = 'PAY'            
            
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg            
            
IF @@ERROR != 0            
 BEGIN            
  SET @intError = 1            
  GOTO ERRORHANDLER            
 END            
            
/******************************************************************            
  Payment Record Mapping - 3 - Other Offsets            
*******************************************************************/            
           
SET @varLogMsg = 'Payment Record Mapping - 3 - Other Offsets'            
            
UPDATE D            
SET Field13 = CONVERT(varchar, ISNULL(P.Total, 0))            
FROM #DataIOGenericBAS D            
 INNER JOIN (SELECT CPD.ClaimID, CPD.ClaimPaymentID, CPS.ClaimPaymentStatusCode, SUM(CASE WHEN CPS.ClaimPaymentStatusCode IN ('SCOM','RCOM','RPND') THEN CPD.ComponentAmount * -1 ELSE CPD.ComponentAmount END) as Total                     
    FROM DataIOClaimPaymentDetail CPD            
		inner join DataIOClaimPayment CP
			on CPD.ClaimID = CP.ClaimID
				and CPD.ClaimPaymentID = CP.ClaimPaymentID  
				and CPD.mapJobID = CP.mapJobID
				AND CP.PaymentTypeCode <> 'RIS'
     INNER JOIN DataIOClaimPaymentStatus CPS            
      ON CPS.mapJobID = CPD.mapJobID            
      AND CPS.ClaimID = CPD.ClaimID            
      AND CPS.ClaimPaymentID = CPD.ClaimPaymentID            
     INNER JOIN basComponentRefTable CRef            
      ON CPD.ComponentCode = CRef.ComponentCode          
      AND CPD.mapJobID = CRef.mapJobID            
    WHERE CPD.mapJobID = @intJobID            
     AND CPD.ComponentCode NOT IN ('ERPSS','ERFSS','PSS','FSS','SSR')            
     AND CRef.ComponentCategoryCode = 'OFF'            
    GROUP BY CPD.ClaimID, CPD.ClaimPaymentID, CPS.ClaimPaymentStatusCode) P            
  ON D.KeyField2 = P.ClaimID            
 AND D.KeyField3 = P.ClaimPaymentID            
  AND D.KeyField1 = P.ClaimPaymentStatusCode            
WHERE D.mapRecordType = 'PAY'            
            
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg            
            
IF @@ERROR != 0            
 BEGIN            
  SET @intError = 1            
  GOTO ERRORHANDLER            
 END            
            
/******************************************************************            
  Payment Record Mapping - 4 - SS Offsets            
*******************************************************************/            
            
SET @varLogMsg = 'Payment Record Mapping - 4 - SS Offsets'            
            
UPDATE D          
SET Field14 = CONVERT(varchar, ISNULL(P.Total, 0))            
FROM #DataIOGenericBAS D            
 INNER JOIN (SELECT CPD.ClaimID, CPD.ClaimPaymentID, CPS.ClaimPaymentStatusCode, SUM(CASE WHEN CPS.ClaimPaymentStatusCode IN ('SCOM','RCOM','RPND') THEN CPD.ComponentAmount * -1 ELSE CPD.ComponentAmount END) as Total                         
    FROM DataIOClaimPaymentDetail CPD            
		inner join DataIOClaimPayment CP
			on CPD.ClaimID = CP.ClaimID
				and CPD.ClaimPaymentID = CP.ClaimPaymentID  
				and CPD.mapJobID = CP.mapJobID
				AND CP.PaymentTypeCode <> 'RIS'
     INNER JOIN DataIOClaimPaymentStatus CPS            
      ON CPS.mapJobID = CPD.mapJobID            
      AND CPS.ClaimID = CPD.ClaimID            
      AND CPS.ClaimPaymentID = CPD.ClaimPaymentID            
    WHERE CPD.mapJobID = @intJobID            
     AND CPD.ComponentCode IN ('ERPSS','ERFSS','PSS','FSS','SSR')            
    GROUP BY CPD.ClaimID, CPD.ClaimPaymentID, CPS.ClaimPaymentStatusCode) P            
  ON D.KeyField2 = P.ClaimID            
  AND D.KeyField3 = P.ClaimPaymentID            
  AND D.KeyField1 = P.ClaimPaymentStatusCode            
WHERE D.mapRecordType = 'PAY'            
            
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg            
            
IF @@ERROR != 0            
 BEGIN            
  SET @intError = 1            
  GOTO ERRORHANDLER            
 END            
              
        
		/*************************************************************************
		Clear Diagnosis fields  *(Set Claim Fields 34-36 to null)
		*************************************************************************/	
		if @BlankDiagnosisFields = 1 
		Begin  

			SET @varLogMsg = 'Clear Diagnosis fields  *(Set Claim Fields 34-36 to null)'

			UPDATE DIO
			SET   Field34 = Null,
				  Field35 = Null,
				  Field36 = Null
				--  Field60= 'Blank Diagnosis fields'
			FROM #DataIOGenericBAS DIO

			WHERE mapRecordType = 'CLM' 

			Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
			Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
		 

			SET @varLogMsg = 'Clear Diagnosis fields  *(Set Pay Fields 6 to null)'

			UPDATE DIO
			SET   Field6  = Null
				--  Field60= 'Blank Diagnosis fields'
			FROM #DataIOGenericBAS DIO

			WHERE mapRecordType = 'PAY' 

			Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
			Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
		
		End
		   
		/*************************************************************************
		Clear pay file only Diagnosis fields  
		*************************************************************************/	
		if @BlankPayDiagnosisFieldsOnly = 1 
		Begin  

			SET @varLogMsg = 'Clear Diagnosis fields  *(Set Pay Fields 6 to null)'

			UPDATE DIO
			SET   Field6  = Null
			FROM #DataIOGenericBAS DIO

			WHERE mapRecordType = 'PAY' 

			Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
			Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
		
		End


		/*************************************************************************
		Error out ASO claims received before start date
		*************************************************************************/	
		Set  @varLogMsg = 'Error out ASO claims received before start date'

		Update DIO
			Set mapErrorCode = '95'
		From #DataIOGenericBAS DIO

            inner join #ASOPolicyIDs
		    on DIO.Field3 = #ASOPolicyIDs.PlanID

		Where	mapRecordType = 'CLM' 
		and Cast(DIO.Field15 as date) < Cast(@ASOClaimReceivedStartDate as date)
		

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		Set  @varLogMsg =  'ASOPolicyIDs' + @ASOPolicyID +
						   ', @ASOClaimReceivedStartDate: ' +  Cast(@ASOClaimReceivedStartDate as Varchar)
      
	    Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg


		/*************************************************************************
		Error out fully insured claims received before 1 year prior to first file transfer date
		*************************************************************************/	
		Set  @varLogMsg = 'Error out fully insured claims received before 1 year prior to first file transfer date'

		Update DIO
			Set mapErrorCode = '90'
		From #DataIOGenericBAS DIO

			inner join #FullyInsuredPolicyIDs
				on DIO.Field3 = #FullyInsuredPolicyIDs.PlanID


		Where	mapRecordType = 'CLM' 
		and Cast(DIO.Field15 as date) < Cast(dateadd(yy,-1,@FirstFileTransferDate) as date)

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		Set  @varLogMsg =  'FullyInsuredPolicyID:' + Cast(@FullyInsuredPolicyID as Varchar ) +
						   ', FirstFileTransferDate (-1 year): ' +  Cast(Dateadd(yy,-1,@FirstFileTransferDate) as Varchar)
      
	    Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Error out Payments with no ClaimID 
		*************************************************************************/	
		
		Set  @varLogMsg = 'Error out Payments with no ClaimID '

		Select Distinct 
			DIO_Clm.KeyField2 as K2, 
			DIO_Clm.mapRecordType as RType  
		into #ValidClaims 
		From #DataIOGenericBAS DIO_Clm  
		Where 
			DIO_Clm.mapRecordType = 'CLM' 
			and DIO_Clm.mapErrorCode is null

		Update DIO_Pay
			Set mapErrorCode = '97'

		From #DataIOGenericBAS DIO_Pay

		Left Join #ValidClaims DIO_Clm on  
			DIO_Clm.K2 = DIO_Pay.KeyField2

		where 
			DIO_Pay.mapRecordType = 'PAY'
			and DIO_Clm.RType is null

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		Drop table #ValidClaims	


 update D
 set Field71 = year(convert(datetime,Field70))
 from #DataIOGenericBAS D
 where D.mapRecordType = 'PAY'

 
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
	,[Field33]
	,[Field34]
	,[Field35]
	,[Field36]
	,[Field37]
	,[Field38]
	,[Field39]
	,[Field40]
	,[Field41]
	,[Field42]
	,[Field43]
	,[Field44]
	,[Field45]
	,[Field46]
	,[Field47]
	,[Field60]
	,[Field70]
	,[Field71])
SELECT DISTINCT 
	 @intJobID														-- [mapJobID]
	,@intJobRunLogID												-- [mapJobRunLogID]
	,0																-- [mapDirectionFlag]
	,@intSystemID													-- [mapSystemID]
	,@intClientID ,													-- [mapClientID]
	[mapRecordType] ,
	[mapActionCode] ,
	[mapErrorCode] ,
	[KeyField1],
	[KeyField2],
	[KeyField3],
	[Field1] ,
	[Field2] ,
	[Field3] ,
	[Field4] ,
	[Field5] ,
	[Field6] ,
	[Field7] ,
	[Field8] ,
	[Field9] ,
	[Field10],
	[Field11],
	[Field12],
	[Field13],
	[Field14],
	[Field15],
	[Field16],
	[Field17],
	[Field18],
	[Field19],
	[Field20],
	[Field21],
	[Field22],
	[Field23],
	[Field24],
	[Field25],
	[Field26],
	[Field27],
	[Field28],
	[Field29],
	[Field30],
	[Field31],
	[Field32],
	[Field33],
	[Field34],
	[Field35],
	[Field36],
	[Field37],
	[Field38],
	[Field39],
	[Field40],
	[Field41],
	[Field42],
	[Field43],
	[Field44],
	[Field45],
	[Field46],
	[Field47],
	[Field60],
	[Field70],
	[Field71]
from #DataIOGenericBAS
where mapRecordType = 'CLM'
 

 create table #DistinctYears
 (
	mapRecordType varchar(10),
	YearNumber int
 )

 insert into #DistinctYears
 select distinct mapRecordType,
	Field71
 from #DataIOGenericBAS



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
	,[Field33]
	,[Field34]
	,[Field35]
	,[Field36]
	,[Field37]
	,[Field38]
	,[Field39]
	,[Field40]
	,[Field41]
	,[Field42]
	,[Field43]
	,[Field44]
	,[Field45]
	,[Field46]
	,[Field47]
	,[Field60]
	,[Field70]
	,[Field71])
SELECT DISTINCT 
	 @intJobID														-- [mapJobID]
	,@intJobRunLogID												-- [mapJobRunLogID]
	,0																-- [mapDirectionFlag]
	,@intSystemID													-- [mapSystemID]
	,@intClientID ,													-- [mapClientID]
	#DataIOGenericBAS.mapRecordType + Field71,
	[mapActionCode] ,
	[mapErrorCode] ,
	[KeyField1],
	[KeyField2],
	[KeyField3],
	[Field1] ,
	[Field2] ,
	[Field3] ,
	[Field4] ,
	[Field5] ,
	[Field6] ,
	[Field7] ,
	[Field8] ,
	[Field9] ,
	[Field10],
	[Field11],
	[Field12],
	[Field13],
	[Field14],
	[Field15],
	[Field16],
	[Field17],
	[Field18],
	[Field19],
	[Field20],
	[Field21],
	[Field22],
	[Field23],
	[Field24],
	[Field25],
	[Field26],
	[Field27],
	[Field28],
	[Field29],
	[Field30],
	[Field31],
	[Field32],
	[Field33],
	[Field34],
	[Field35],
	[Field36],
	[Field37],
	[Field38],
	[Field39],
	[Field40],
	[Field41],
	[Field42],
	[Field43],
	[Field44],
	[Field45],
	[Field46],
	[Field47],
	[Field60],
	[Field70],
	[Field71]
from #DataIOGenericBAS
	inner join #DistinctYears
		on #DataIOGenericBAS.field71 = #DistinctYears.YearNumber
where #DataIOGenericBAS.mapRecordType = 'CLM'
and @SplitFiles = 1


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
 ,[Field70]
 ,[Field71])            
SELECT DISTINCT 
	 @intJobID														-- [mapJobID]
	,@intJobRunLogID												-- [mapJobRunLogID]
	,0																-- [mapDirectionFlag]
	,@intSystemID													-- [mapSystemID]
	,@intClientID ,													-- [mapClientID]
	[mapRecordType] ,
	[mapActionCode] ,
	[mapErrorCode] ,
	[KeyField1],
	[KeyField2],
	[KeyField3],
	[Field1] ,
	[Field2] ,
	[Field3] ,
	[Field4] ,
	[Field5] ,
	[Field6] ,
	[Field7] ,
	[Field8] ,
	[Field9] ,
	[Field10],
	[Field11],
	[Field12],
	[Field13],
	[Field14],
	[Field15],
	[Field16],
	[Field17],
	[Field70],
	[Field71]
from #DataIOGenericBAS
where mapRecordType = 'PAY'

truncate table #DistinctYears

 insert into #DistinctYears
 select distinct mapRecordType,
	Field71
 from #DataIOGenericBAS
 where mapRecordType = 'PAY'
	and @historicFile = 1

 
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
 ,[Field70]
 ,[Field71])            
SELECT DISTINCT 
	 @intJobID														-- [mapJobID]
	,@intJobRunLogID												-- [mapJobRunLogID]
	,0																-- [mapDirectionFlag]
	,@intSystemID													-- [mapSystemID]
	,@intClientID ,													-- [mapClientID]
	#DataIOGenericBAS.mapRecordType + Field71 ,
	[mapActionCode] ,
	[mapErrorCode] ,
	[KeyField1],
	[KeyField2],
	[KeyField3],
	[Field1] ,
	[Field2] ,
	[Field3] ,
	[Field4] ,
	[Field5] ,
	[Field6] ,
	[Field7] ,
	[Field8] ,
	[Field9] ,
	[Field10],
	[Field11],
	[Field12],
	[Field13],
	[Field14],
	[Field15],
	[Field16],
	[Field17],
	[Field70],
	[Field71]
from #DataIOGenericBAS
	inner join #DistinctYears
		on #DataIOGenericBAS.field71 = #DistinctYears.YearNumber
where #DataIOGenericBAS.mapRecordType = 'PAY'
and @SplitFiles = 1

          
/******************************************************************            
  Claim Trailer Mapping            
*******************************************************************/            
           
		   
create table #SplitDetails
(
	IdentityID int identity(1,1),
	OriginalRecordType varchar(10),
	RecordType varchar(10),
	YearNumber int,
	StartYear varchar(8),
	EndYear varchar(8),
	ClaimRecords int,
	TotalAmount decimal(12,2)
)

insert into #SplitDetails
select mapRecordType,
	mapRecordType + 'TR' + Field71,
	convert(int,Field71),
	Field71 + '0101',
	Field71 + '1231',
	count(*) + 1,
	isnull(sum(convert(decimal(10,2),isnull(Field39,0))),0)
from #DataIOGenericBAS
where mapRecordType = 'CLM'
and mapErrorCode is null
and @SplitFiles = 1
group by mapRecordType, Field71
		
SET @varLogMsg = 'Claim Trailer Mapping'            
            
DECLARE @ClaimRecords int            
DECLARE @TotalAmount Decimal(12,2)            


SELECT @ClaimRecords = COUNT(*) + 1            
FROM #DataIOGenericBAS            
WHERE mapRecordType = 'CLM'            
 AND mapErrorCode is null           

SELECT @TotalAmount = ISNULL(SUM(CONVERT(Decimal(10,2), Field39)), 0)            
FROM #DataIOGenericBAS            
WHERE mapRecordType = 'CLM'            
 AND Field39 IS NOT NULL            
 AND mapErrorCode is null
             
DECLARE @key varchar(30)            
            
SELECT @key = convert(varchar, getdate(), 121)            
            
SELECT @key = REPLACE(@key, '-','')            
SELECT @key = REPLACE(@key, ' ','')            
SELECT @key = REPLACE(@key, ':','')            
SELECT @key = REPLACE(@key, '.','')            
            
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
 ,[Field6])            
SELECT @intJobID      -- [mapJobID]            
 ,@intJobRunLogID     -- [mapJobRunLogID]            
 ,0         -- [mapDirectionFlag]            
 ,@intSystemID      -- [mapSystemID]            
 ,@intClientID      -- [mapClientID]            
 ,'CLMTR'       -- [mapRecordType]            
 ,NULL        -- [mapActionCode]            
 ,NULL        -- [mapErrorCode]            
 ,@key        -- [KeyField1]            
 ,@key        -- [KeyField2]            
 ,@key        -- [KeyField3]            
 ,@ClaimRecords      -- Record Count            
 ,CONVERT(varchar, @TotalAmount)  -- Total Amount Paid            
 ,CONVERT(varchar, @dtPayStart, 101) -- Report Begin Date           
 ,CONVERT(varchar, @dtPayEnd, 101) -- Report End Date            
 ,NULL        -- Filler            
 ,'T'        -- Record Type            
            
SELECT @key = 'SC' + convert(varchar, getdate(), 121)            
            
SELECT @key = REPLACE(@key, '-','')            
SELECT @key = REPLACE(@key, ' ','')            
SELECT @key = REPLACE(@key, ':','')            
SELECT @key = REPLACE(@key, '.','')      


  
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
 ,[Field6])            
SELECT distinct @intJobID      -- [mapJobID]            
 ,@intJobRunLogID     -- [mapJobRunLogID]            
 ,0         -- [mapDirectionFlag]            
 ,@intSystemID      -- [mapSystemID]            
 ,@intClientID      -- [mapClientID]            
 ,RecordType       -- [mapRecordType]            
 ,NULL        -- [mapActionCode]            
 ,NULL        -- [mapErrorCode]            
 ,@key        -- [KeyField1]            
 ,@key        -- [KeyField2]            
 ,@key        -- [KeyField3]            
 ,ClaimRecords      -- Record Count            
 ,TotalAmount  -- Total Amount Paid            
 ,CONVERT(varchar, @dtPayStart, 101) -- Report Begin Date           
 ,CONVERT(varchar, @dtPayEnd, 101) -- Report End Date            
 ,NULL        -- Filler            
 ,'T'        -- Record Type      
 from #SplitDetails

EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg            
            
IF @@ERROR != 0            
 BEGIN            
  SET @intError = 1            
  GOTO ERRORHANDLER            
 END            
                
/******************************************************************            
  Payment Trailer Mapping            
*******************************************************************/            
            
SET @varLogMsg = 'Payment Trailer Mapping'            
            
DECLARE @PaymentRecords int            
DECLARE @PTotalAmount Decimal(12,2)            
            
SELECT @PaymentRecords = COUNT(*) + 1               
FROM #DataIOGenericBAS            
WHERE mapRecordType = 'PAY'            
 AND mapErrorCode is null    
            
SELECT @PTotalAmount = ISNULL(SUM(CONVERT(Decimal(10,2), Field11)), 0)            
FROM #DataIOGenericBAS            
WHERE mapRecordType = 'PAY'            
 AND Field11 IS NOT NULL            
 AND mapErrorCode is null    
            

truncate table #SplitDetails

insert into #SplitDetails
select mapRecordType,
	mapRecordType + 'TR' + Field71,
	convert(int,Field71),
	Field71 + '0101',
	Field71 + '1231',
	count(*) + 1,
	isnull(sum(convert(decimal(10,2),isnull(Field11,0))),0)
from #DataIOGenericBAS
where mapRecordType = 'PAY'
and mapErrorCode is null
and @historicFile = 1
and @SplitFiles = 1
group by mapRecordType, Field71


DECLARE @Pkey varchar(30)            
            
SELECT @Pkey = convert(varchar, getdate(), 121)            
            
SELECT @Pkey = REPLACE(@key, '-','')            
SELECT @Pkey = REPLACE(@key, ' ','')            
SELECT @Pkey = REPLACE(@key, ':','')            
SELECT @Pkey = REPLACE(@key, '.','')            
            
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
 ,[Field6])            
SELECT   @intJobID      -- [mapJobID]            
 ,@intJobRunLogID -- [mapJobRunLogID]            
 ,0         -- [mapDirectionFlag]            
 ,@intSystemID      -- [mapSystemID]            
 ,@intClientID      -- [mapClientID]            
 ,'PAYTR'       -- [mapRecordType]            
 ,NULL        -- [mapActionCode]            
 ,NULL        -- [mapErrorCode]            
            
 ,@Pkey        -- [KeyField1]            
 ,@Pkey        -- [KeyField2]            
 ,@Pkey        -- [KeyField3]            
 ,@PaymentRecords     -- Record Count            
 ,CONVERT(varchar, @PTotalAmount) -- Total Amount Paid            
 ,CONVERT(varchar, @dtPayStart, 101) -- Report Begin Date            
 ,CONVERT(varchar, @dtPayEnd, 101) -- Report End Date            
 ,NULL        -- Filler            
 ,'T'        -- Record Type            
            
  
SELECT @Pkey = 'SP' + convert(varchar, getdate(), 121)            
            
SELECT @Pkey = REPLACE(@key, '-','')            
SELECT @Pkey = REPLACE(@key, ' ','')            
SELECT @Pkey = REPLACE(@key, ':','')            
SELECT @Pkey = REPLACE(@key, '.','')            
            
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
 ,[Field6])            
SELECT distinct  @intJobID      -- [mapJobID]            
 ,@intJobRunLogID -- [mapJobRunLogID]            
 ,0         -- [mapDirectionFlag]            
 ,@intSystemID      -- [mapSystemID]            
 ,@intClientID      -- [mapClientID]            
 ,RecordType       -- [mapRecordType]            
 ,NULL        -- [mapActionCode]            
 ,NULL        -- [mapErrorCode]            
            
 ,@Pkey        -- [KeyField1]            
 ,@Pkey        -- [KeyField2]            
 ,@Pkey        -- [KeyField3]            
 ,ClaimRecords      -- Record Count            
 ,TotalAmount  -- Total Amount Paid            
 ,CONVERT(varchar, @dtPayStart, 101) -- Report Begin Date            
 ,CONVERT(varchar, @dtPayEnd, 101) -- Report End Date            
 ,NULL        -- Filler            
 ,'T'        -- Record Type    
 from #SplitDetails
 

EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg            
  
IF @@ERROR != 0            
 BEGIN            
  SET @intError = 1            
  GOTO ERRORHANDLER            
 END            
            
/******************************************************************            
  Formatting - Zero Padding            
*******************************************************************/            
            
SET @varLogMsg = 'Formatting - Zero Padding'            
            
--Claim Records            
UPDATE D            
SET Field8 = CASE WHEN Field8 IS NULL THEN '0' ELSE Field8 END,            
 Field30 = CASE WHEN Field30 IS NULL THEN '0' ELSE Field30 END,            
 Field31 = CASE WHEN Field31 IS NULL THEN '0' ELSE Field31 END,            
 Field33 = CASE WHEN Field33 IS NULL THEN '0' ELSE Field33 END            
FROM DataIOGenericBAS D            
WHERE D.mapJobID = @intJobID            
 AND D.mapRecordType like 'CLM%'            
and d.mapRecordType not like 'CLMTR%'
            
UPDATE D            
SET Field8 =             
 CASE            
  WHEN CONVERT(MONEY, Field8) < 0            
  THEN '-' + REPLACE(REPLACE(STR(REPLACE(CONVERT(MONEY,Field8,2),'.',''),11),' ','0'),'-','0')            
  ELSE REPLACE(STR(REPLACE(CONVERT(MONEY,Field8,2),'.',''),12),' ','0')            
 END,            
 Field30 =             
 CASE            
  WHEN CONVERT(MONEY, Field30) < 0            
  THEN '-' + REPLACE(REPLACE(STR(REPLACE(CONVERT(MONEY,Field30,2),'.',''),11),' ','0'),'-','0')            
  ELSE REPLACE(STR(REPLACE(CONVERT(MONEY,Field30,2),'.',''),12),' ','0')            
 END,            
 Field31 =             
 CASE            
  WHEN CONVERT(MONEY, Field31) < 0            
  THEN '-' + REPLACE(REPLACE(STR(REPLACE(CONVERT(MONEY,Field31,2),'.',''),11),' ','0'),'-','0')            
  ELSE REPLACE(STR(REPLACE(CONVERT(MONEY,Field31,2),'.',''),12),' ','0')            
 END,            
 Field33 =             
 CASE            
  WHEN CONVERT(MONEY, Field33) < 0            
  THEN '-' + REPLACE(REPLACE(STR(REPLACE(CONVERT(MONEY,Field33,2),'.',''),11),' ','0'),'-','0')            
  ELSE REPLACE(STR(REPLACE(CONVERT(MONEY,Field33,2),'.',''),12),' ','0')            
 END,            
 Field39 =             
 CASE            
  WHEN CONVERT(MONEY, Field39) < 0            
  THEN '-' + REPLACE(REPLACE(STR(REPLACE(CONVERT(MONEY,Field39,2),'.',''),11),' ','0'),'-','0')            
  ELSE REPLACE(STR(REPLACE(CONVERT(MONEY,Field39,2),'.',''),12),' ','0')            
 END            
FROM DataIOGenericBAS D            
WHERE D.mapJobID = @intJobID            
 AND D.mapRecordType like 'CLM%'            
and d.mapRecordType not like 'CLMTR%'
            
--Payment Records            
UPDATE D            
SET Field11 = CASE WHEN Field11 IS NULL THEN '0' ELSE Field11 END,            
 Field12 = CASE WHEN Field12 IS NULL THEN '0' ELSE Field12 END,            
 Field13 = CASE WHEN Field13 IS NULL THEN '0' ELSE Field13 END,            
 Field14 = CASE WHEN Field14 IS NULL THEN '0' ELSE Field14 END            
FROM DataIOGenericBAS D            
WHERE D.mapJobID = @intJobID            
 AND D.mapRecordType like 'PAY%'            
and d.mapRecordType not like 'PAYTR%'
            
UPDATE D            SET Field11 =             
 CASE            
  WHEN CONVERT(MONEY, Field11) < 0            
  THEN '-' + REPLACE(REPLACE(STR(REPLACE(CONVERT(MONEY,Field11,2),'.',''),11),' ','0'),'-','0')            
  ELSE REPLACE(STR(REPLACE(CONVERT(MONEY,Field11,2),'.',''),12),' ','0')            
 END,            
 Field12 =             
 CASE          
  WHEN CONVERT(MONEY, Field12) < 0            
  THEN '-' + REPLACE(REPLACE(STR(REPLACE(CONVERT(MONEY,Field12,2),'.',''),11),' ','0'),'-','0')            
  ELSE REPLACE(STR(REPLACE(CONVERT(MONEY,Field12,2),'.',''),12),' ','0')            
 END,            
 Field13 =             
 CASE            
  WHEN CONVERT(MONEY, Field13) < 0            
  THEN '-' + REPLACE(REPLACE(STR(REPLACE(CONVERT(MONEY,Field13,2),'.',''),11),' ','0'),'-','0')            
  ELSE REPLACE(STR(REPLACE(CONVERT(MONEY,Field13,2),'.',''),12),' ','0')            
 END,            
 Field14 =             
 CASE            
  WHEN CONVERT(MONEY, Field14) < 0            
  THEN '-' + REPLACE(REPLACE(STR(REPLACE(CONVERT(MONEY,Field14,2),'.',''),11),' ','0'),'-','0')            
  ELSE REPLACE(STR(REPLACE(CONVERT(MONEY,Field14,2),'.',''),12),' ','0')            
 END            
FROM DataIOGenericBAS D            
WHERE D.mapJobID = @intJobID            
 AND D.mapRecordType like 'PAY%'            
and d.mapRecordType not like 'PAYTR%'
            
--Trailer Records            
UPDATE D            
SET Field1 = REPLACE(STR(REPLACE(CONVERT(INT,Field1,2),'.',''),15),' ','0'),            
 Field2 =             
 CASE            
  WHEN CONVERT(MONEY, Field2) < 0            
  THEN '-' + REPLACE(REPLACE(STR(REPLACE(CONVERT(MONEY,Field2,2),'.',''),14),' ','0'),'-','0')            
  ELSE REPLACE(STR(REPLACE(CONVERT(MONEY,Field2,2),'.',''),15),' ','0')            
 END            
FROM DataIOGenericBAS D            
WHERE D.mapJobID = @intJobID        
 AND (D.mapRecordType like 'PAYTR%' or D.mapRecordType like 'CLMTR%')
            
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg            
            
IF @@ERROR != 0            
 BEGIN            
  SET @intError = 1            
  GOTO ERRORHANDLER            
 END  
  
drop table #ASOPolicyIDs
drop table #FullyInsuredPolicyIDs
drop table #DataIOGenericBAS
drop table #OffsetTotals
drop table #SSOffsetTotals
drop table #ClaimValuesStep1
drop table #ClaimValuesStep2
drop table #ClaimValuesStep3
drop table #LastPaymentDates
drop table #ClaimPaymentStatusCodes
drop table #BasePayments
drop table #OffsetIndicators
drop table #RetirementOffsetIndicators
drop table #WorkersCompOffsetIndicators
drop table #MaxPaymentPeriodEndDates
drop table #CalendarDaysStep1
drop table #CalendarDaysStep2
drop table #OtherComponentCodeClaims
drop table #SplitDetails
drop table #DistinctYears

 RETURN

ERRORHANDLER:            
 --Get the SP name            
 SELECT @varSPName = object_name(@@procid)            
            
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
