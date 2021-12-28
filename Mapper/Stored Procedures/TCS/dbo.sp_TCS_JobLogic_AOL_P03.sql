CREATE PROCEDURE stage.sp_TCS_JobLogic_AOL_P03
       (  
        @intClientID	  	as int,   
		@intJobID    		as int,
		@intSystemID		as int,
		@intJobRunLogID		as int,
		@intTestMode  		as int,  
		@intAuditMode  		as int,  
		@intTrackChanges	as int  
       )  
  
  
AS  
  
  
/******************************************************************  
Purpose :	Perform custom job logic for the AOL P03
  
Inputs  :   

Returns :   None  
  
Authors :	Jeremy Gannaway		08/09/2011  
  
History:    
 
Notes:  
 
*******************************************************************/  

/*
	DECLARE	@intClientID		int
	DECLARE	@intJobID			int
	DECLARE @intSystemID		int
	DECLARE	@intJobRunLogID		int
	DECLARE	@intTestMode		int
	DECLARE	@intAuditMode		int
	DECLARE	@intTrackChanges	int

	SET 	@intClientID		= 22021
	SET		@intJobID 			= 1633
	SET		@intSystemID		= 3
	SET		@intJobRunLogID		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
	
	EXEC sp_TCS_JobLogic_AOL_P03	@intClientID,
									@intJobID,
									@intSystemID,
									@intJobRunLogID,
									@intTestMode,
									@intAuditMode,
									@intTrackChanges
*/

  
DECLARE @intError			int  
DECLARE @varMessage			varchar(2000)  
DECLARE @varSPName			varchar(100)  
DECLARE @varLogMsg			varchar(255)

DECLARE	@vcRegValue			varchar(255)
DECLARE @runDate			datetime

SET  @varSPName = 'sp_TCS_JobLogic_AOL_P03' 

/******************************************************************  
  Set Run Date  
*******************************************************************/   
SET @varLogMsg = 'Set Run Date'   
  
EXEC sp_mapGetDBRegValue	@intClientID,   
							@intJobID,   
							'JobRunDate',  
							@vcRegValue OUTPUT  
         
IF (@vcRegValue IS NULL OR ISDATE(@vcRegValue) = 0)  
BEGIN  
	SET @runDate = GetDate()  
END  
ELSE  
BEGIN  
	SET @runDate = CONVERT(datetime, @vcRegValue)  
END  
  
SET @vcRegValue = NULL  
  
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg   
  
IF @@ERROR != 0     
 BEGIN    
  SET @intError = 1    
  GOTO ERRORHANDLER    
 END  

/*************************************************************************
  Create Temp Table with Claims in EP
*************************************************************************/ 

SET	@varLogMsg = 'Create Temp Table with Claims in EP'

SELECT DISTINCT ClaimID, ClaimPaymentID, ComponentCode INTO #tmp
FROM DataIOClaimPaymentDetail CPD		
WHERE CPD.mapJobID = @intJobID
	AND CPD.ComponentCode = 'EP'

CREATE NONCLUSTERED INDEX IDX_tmp ON #tmp (ClaimID, ClaimPaymentID, ComponentCode)

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg		

IF @@ERROR != 0   
 BEGIN  
  SET @intError = 1  
  GOTO ERRORHANDLER  
 END 

/*************************************************************************
  Create Detail Records - 1
*************************************************************************/ 

SET	@varLogMsg = 'Create Detail Records - 1'

INSERT INTO DataIOGeneric            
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
	,[Field17])
SELECT DISTINCT  @intJobID							-- [mapJobID]            
	,@intJobRunLogID								-- [mapJobRunLogID]            
	,0												-- [mapDirectionFlag]            
	,@intSystemID									-- [mapSystemID]            
	,@intClientID									-- [mapClientID]            
	,'DTL'											-- [mapRecordType]            
	,NULL											-- [mapActionCode]            
	,NULL											-- [mapErrorCode]
	
	,C.ClaimID										-- ClaimID
	,CP.ClaimPaymentID 								-- ClaimPaymentID		
	,CASE											-- ATP Code
		WHEN CP.ClaimPaymentID IS NULL THEN '220'
		ELSE '225'
	 END
	,CASE											-- Company
		WHEN RTRIM(r8.CompanyCode) = 'NET' THEN 'AOL-NSCP'
		WHEN RTRIM(r8.CompanyCode) = 'CSI' THEN 'AOL-CIS'
		WHEN RTRIM(r8.CompanyCode) = 'WHE' THEN 'AOL-WHEN'
		ELSE 'AOL-' + RTRIM(r8.CompanyCode)
	 END
	,M.SSN											-- SSN
	,M.NameLast										-- LastName
	,M.NameFirst									-- FirstName	
	,r8.EmployeeIdentifier							-- EEID
	,CASE											-- ATP Code	
		WHEN CP.ClaimPaymentID IS NULL THEN '220'
		ELSE '225'
	 END
	,NULL											-- Claimant Check Amount
	,NULL											-- Offsets
	,NULL											-- Disability Date
	,NULL											-- Benefit Begin Date
	,NULL											-- Approved Through Date
	,CONVERT(VARCHAR(10), CP.PaymentPeriodEndDate, 101) --Paid Through Date
	,NULL											-- Work State
	,NULL											-- Status
	,NULL											-- Status Reason
	,NULL											-- Maternity Flag
	,NULL											-- New Flag	
FROM DataIOClaim C
	INNER JOIN DataIOMember M
		ON M.SubscriberID = C.ClaimantCustomerID
		AND M.mapJobID = C.mapJobID
	INNER JOIN dwMapRecord8 r8
		ON r8.TaxpayerIdentifier = M.SSN
		AND r8.mapJobID = M.mapJobID
	LEFT JOIN DataIOClaimPayment CP
		ON C.ClaimID = CP.ClaimID
		AND C.mapJobID = CP.mapJobID
WHERE C.mapJobID = @intJobID
			
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg		

IF @@ERROR != 0   
 BEGIN  
  SET @intError = 1  
  GOTO ERRORHANDLER  
 END 

/*************************************************************************
  Create Detail Records - 2
*************************************************************************/ 

SET	@varLogMsg = 'Create Detail Records - 2'

INSERT INTO DataIOGeneric            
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
	,[Field17])
SELECT DISTINCT  @intJobID							-- [mapJobID]            
	,@intJobRunLogID								-- [mapJobRunLogID]            
	,0												-- [mapDirectionFlag]            
	,@intSystemID									-- [mapSystemID]            
	,@intClientID									-- [mapClientID]            
	,'DTL'											-- [mapRecordType]            
	,NULL											-- [mapActionCode]            
	,NULL											-- [mapErrorCode]
	
	,C.ClaimID										-- ClaimID
	,t.ClaimPaymentID 								-- ClaimPaymentID		
	,'220'											-- ATP Code		
	,CASE											-- Company
		WHEN RTRIM(r8.CompanyCode) = 'NET' THEN 'AOL-NSCP'
		WHEN RTRIM(r8.CompanyCode) = 'CSI' THEN 'AOL-CIS'
		WHEN RTRIM(r8.CompanyCode) = 'WHE' THEN 'AOL-WHEN'
		ELSE 'AOL-' + RTRIM(r8.CompanyCode)
	 END
	,M.SSN											-- SSN
	,M.NameLast										-- LastName
	,M.NameFirst									-- FirstName	
	,r8.EmployeeIdentifier							-- EEID
	,'220'											-- ATP Code			
	,NULL											-- Claimant Check Amount
	,NULL											-- Offsets
	,NULL											-- Disability Date
	,NULL											-- Benefit Begin Date
	,NULL											-- Approved Through Date
	,NULL											-- Paid Through Date
	,NULL											-- Work State
	,NULL											-- Status
	,NULL											-- Status Reason
	,NULL											-- Maternity Flag
	,NULL											-- New Flag	
FROM DataIOClaim C
	INNER JOIN DataIOMember M
		ON M.SubscriberID = C.ClaimantCustomerID
		AND M.mapJobID = C.mapJobID
	INNER JOIN dwMapRecord8 r8
		ON r8.TaxpayerIdentifier = M.SSN
		AND r8.mapJobID = M.mapJobID
	INNER JOIN #tmp t
		ON t.ClaimID = C.ClaimID			
WHERE C.mapJobID = @intJobID
			
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg		

IF @@ERROR != 0   
 BEGIN  
  SET @intError = 1  
  GOTO ERRORHANDLER  
 END 

/*************************************************************************
  Additional Mapping - Claimant Check Amount (Gross Benefit)
*************************************************************************/ 

SET	@varLogMsg = 'Additional Mapping - Claimant Check Amount (Gross Benefit)'

--Non-EP
UPDATE D
SET Field7 = CONVERT(varchar, Tmp.Total)
FROM DataIOGeneric D
	INNER JOIN	(SELECT CPD.ClaimID, CPD.ClaimPaymentID, SUM(ISNULL(CPD.ComponentAmount, 0)) as Total
				 FROM DataIOGeneric D1           
					INNER JOIN DataIOClaimPaymentDetail CPD             
						ON D1.KeyField1 = CPD.ClaimID            
						AND D1.KeyField2 = CPD.ClaimPaymentID
						AND D1.mapJobID = CPD.mapJobID						                    
					INNER JOIN basComponentRefTable CRef            
						ON CPD.ComponentCode = CRef.ComponentCode       
						AND CRef.mapJobID = CPD.mapJobID  
				 WHERE CRef.ComponentCategoryCode IN ('BEN','ADD')
					AND D1.mapJobID = @intJobID
					AND D1.KeyField3 = '225'
				 GROUP BY CPD.ClaimID, CPD.ClaimPaymentID) Tmp
		ON Tmp.ClaimID = D.KeyField1
		AND Tmp.ClaimPaymentID = D.KeyField2
WHERE D.mapJobID = @intjobID
	AND D.KeyField3 = '225'

--EP
UPDATE D
SET Field7 = CONVERT(varchar, Tmp.Total)
FROM DataIOGeneric D
	INNER JOIN	(SELECT CPD.ClaimID, CPD.ClaimPaymentID, SUM(ISNULL(CPD.ComponentAmount, 0)) as Total
				 FROM DataIOGeneric D1           
					INNER JOIN DataIOClaimPaymentDetail CPD             
						ON D1.KeyField1 = CPD.ClaimID            
						AND D1.KeyField2 = CPD.ClaimPaymentID
						AND D1.mapJobID = CPD.mapJobID
				 WHERE CPD.ComponentCode = 'EP'
					AND D1.mapJobID = @intJobID
					AND D1.KeyField3 = '225'
				 GROUP BY CPD.ClaimID, CPD.ClaimPaymentID) Tmp
		ON Tmp.ClaimID = D.KeyField1
		AND Tmp.ClaimPaymentID = D.KeyField2
WHERE D.mapJobID = @intjobID
	AND D.KeyField3 = '220'        

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg		

IF @@ERROR != 0   
 BEGIN  
  SET @intError = 1  
  GOTO ERRORHANDLER  
 END 

/*************************************************************************
  Additional Mapping - Compute Offsets
*************************************************************************/ 

SET	@varLogMsg = 'Additional Mapping - Compute Offsets'

UPDATE D
SET Field8 = CONVERT(varchar, Tmp.Total)
FROM DataIOGeneric D
	INNER JOIN	(SELECT CPD.ClaimID, CPD.ClaimPaymentID, SUM(ISNULL(CPD.ComponentAmount, 0)) as Total
				 FROM DataIOGeneric D1           
					INNER JOIN DataIOClaimPaymentDetail CPD             
						ON D1.KeyField1 = CPD.ClaimID            
						AND D1.KeyField2 = CPD.ClaimPaymentID
						AND D1.mapJobID = CPD.mapJobID						                    
					INNER JOIN basComponentRefTable CRef            
						ON CPD.ComponentCode = CRef.ComponentCode       
						AND CRef.mapJobID = CPD.mapJobID  
				 WHERE CRef.ComponentCategoryCode IN ('OFF')
					AND D1.mapJobID = @intJobID
					AND D1.KeyField3 = '225'
				 GROUP BY CPD.ClaimID, CPD.ClaimPaymentID) Tmp
		ON Tmp.ClaimID = D.KeyField1
		AND Tmp.ClaimPaymentID = D.KeyField2
WHERE D.mapJobID = @intjobID
	AND D.KeyField3 = '225'
        

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg		

IF @@ERROR != 0   
 BEGIN  
  SET @intError = 1  
  GOTO ERRORHANDLER  
 END 

/*************************************************************************
  Additional Mapping - Disability Date, Approved-Through Date
*************************************************************************/ 

SET	@varLogMsg = 'Additional Mapping - Disability Date, Approved-Through Date'

UPDATE D
SET Field9 = CONVERT(VARCHAR(10), CI.DisabilityBeginDate, 101),
	Field11 = CONVERT(VARCHAR(10), CI.DisabilityCertifyEndDate, 101)
FROM DataIOGeneric D
	INNER JOIN DataIOClaimantInfo CI
		ON D.KeyField1 = CI.ClaimID            		
		AND D.mapJobID = CI.mapJobID                     
WHERE D.mapJobID = @intjobID
        

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg		

IF @@ERROR != 0   
 BEGIN  
  SET @intError = 1  
  GOTO ERRORHANDLER  
 END 

/*************************************************************************
  Additional Mapping - Benefit Begin Date, Maternity Flag
*************************************************************************/ 

SET	@varLogMsg = 'Additional Mapping - Benefit Begin Date, Maternity Flag'

UPDATE D
SET Field10 =	CASE
					WHEN Field6 = '220' THEN CONVERT(VARCHAR(10), DATEADD(dd, 1, CI.LastWorkDate), 101)
					WHEN UserEliminationPeriodEndDate IS NULL THEN CONVERT(VARCHAR(10), DATEADD(dd, 1, STD.PlanEliminationPeriodEndDate), 101)
					ELSE CONVERT(VARCHAR(10), DATEADD(dd, 1, STD.UserEliminationPeriodEndDate), 101)
				END,
	Field16 = CASE 
				WHEN LEFT(CI.PrimaryDiagnosisCode, 3) LIKE '6[3-6][0-9]' 
						OR 
					 LEFT(CI.PrimaryDiagnosisCode, 3) LIKE '67[0-6]' 
				THEN 'Y'			
			  END
FROM DataIOGeneric D
	INNER JOIN DataIOSTDClaimCoverage STD
		ON STD.mapJobID = D.mapJobID
		AND STD.ClaimID = D.KeyField1 
	INNER JOIN DataIOClaimantInfo CI	
		ON CI.mapJobID = D.mapJobID
		AND CI.ClaimID = D.KeyField1
WHERE D.mapJobID = @intJobID

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg		

IF @@ERROR != 0   
 BEGIN  
  SET @intError = 1  
  GOTO ERRORHANDLER  
 END 

/*************************************************************************
  Additional Mapping - Paid Through Date
*************************************************************************/ 

SET	@varLogMsg = 'Additional Mapping - Paid Through Date'

UPDATE D
SET Field12 = CONVERT(VARCHAR(10), CP.PaymentPeriodEndDate, 101)
FROM DataIOGeneric D
	INNER JOIN DataIOClaimPayment CP
		ON D.mapJobID = CP.mapJobID
		AND D.KeyField1 = CP.ClaimID
		AND D.KeyField2 = CP.ClaimPaymentID
WHERE D.mapJobID = @intJobID
	AND D.KeyField2 IS NOT NULL

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg		

IF @@ERROR != 0   
 BEGIN  
  SET @intError = 1  
  GOTO ERRORHANDLER  
 END 

/*************************************************************************
  Additional Mapping - Work State
*************************************************************************/ 

SET	@varLogMsg = 'Additional Mapping - Work State'

UPDATE D
SET Field13 = Demo.WorkStateProvince
FROM DataIOGeneric D
	INNER JOIN DataIOTCSDemo Demo
		ON D.mapJobID = Demo.mapJobID
		AND D.Field2 = Demo.EmployeeTaxpayerID		
WHERE D.mapJobID = @intJobID

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg		

IF @@ERROR != 0   
 BEGIN  
  SET @intError = 1  
  GOTO ERRORHANDLER  
 END 

/*************************************************************************
  Additional Mapping - Status and Status Reason
*************************************************************************/ 

SET	@varLogMsg = 'Status and Status Reason'

UPDATE D
SET Field14 = M.OCICurrentStatus,
	Field15 = M.OCIStatusReason
FROM DataIOGeneric D
	INNER JOIN basClaimStatus CS
		ON D.KeyField1 = CS.ClaimID
		AND D.mapJobID = CS.mapJobID
	INNER JOIN carOCIBASClaimStatusMapping M
		ON M.BASEventCode = CS.ClaimStatusEventCode
		AND M.BASTypeCode = CS.ClaimStatusTypeCode
		AND M.BASReasonCode = CS.ClaimStatusReasonCode		
WHERE D.mapJobID = @intJobID

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg		

IF @@ERROR != 0   
 BEGIN  
  SET @intError = 1  
  GOTO ERRORHANDLER  
 END 
 
/*************************************************************************
  Additional Mapping - New Flag
*************************************************************************/ 

SET	@varLogMsg = 'Additional Mapping - New Flag'

UPDATE D
SET Field17 = 'Y'
FROM DataIOGeneric D
	LEFT JOIN ArchiveDataIOGenericHistory A
		ON D.mapJobID = A.mapJobID
		AND D.Field2 = A.Field2
WHERE D.mapJobID = @intJobID
	AND A.mapJobID IS NULL

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg		

IF @@ERROR != 0   
 BEGIN  
  SET @intError = 1  
  GOTO ERRORHANDLER  
 END 

/*************************************************************************
  Update NULL Claimant Check Amounts
*************************************************************************/ 

SET	@varLogMsg = 'Update NULL Claimant Check Amounts'

UPDATE D
SET Field5 = '0.00'
FROM DataIOGeneric D
WHERE D.mapJobID = @intJobID
	AND D.Field5 IS NULL
			
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg		

IF @@ERROR != 0   
 BEGIN  
  SET @intError = 1  
  GOTO ERRORHANDLER  
 END 
 
/*************************************************************************
  Update NULL KeyField2
*************************************************************************/ 

SET	@varLogMsg = 'Update NULL KeyField2'

UPDATE D
SET KeyField2 = KeyField3
FROM DataIOGeneric D
WHERE D.mapJobID = @intJobID
	AND D.KeyField2 IS NULL
			
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg		

IF @@ERROR != 0   
 BEGIN  
  SET @intError = 1  
  GOTO ERRORHANDLER  
 END 

DROP TABLE #tmp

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
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	
	/*************************************************************************
		Log Error and Conclude Job Logging to mapDataProcessorMonitor
	*************************************************************************/
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0, 0
	
	
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
