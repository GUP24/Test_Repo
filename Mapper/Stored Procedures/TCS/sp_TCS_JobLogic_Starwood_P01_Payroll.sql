CREATE PROCEDURE stage.sp_TCS_JobLogic_Starwood_P01_Payroll  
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
BEGIN
  
/******************************************************************  
Purpose : This Proc will run job-specific logic for the Starwood P01  
  
Inputs  :   @intClientID  
			@intJobID  
			@intSystemID  
			@intJobRunLogID  
			@intTestMode  
			@intAuditMode
			@intTrackChanges
Returns :   None  
  
Authors : G FINN	12-Jan-2011
  
History:   
  
Notes:    
  
*******************************************************************/  
  
DECLARE @varMessage	VARCHAR(255)  
DECLARE @varSPName	VARCHAR(50)  
  
DECLARE @varStoredProc	VARCHAR(200)  
DECLARE @varLogMsg		VARCHAR(500)  
DECLARE @nDetailRecordCount	INT  

DECLARE @dteCurrentDate DATETIME
DECLARE @dteBeginDate DATETIME

/*  
 DECLARE @intClientID  int  
 DECLARE @intJobID   int  
 DECLARE @intJobRunLogID  int  
 DECLARE @intTestMode  int  
 DECLARE @intAuditMode  int  
 DECLARE @intTrackChanges int  
  
 SET  @intClientID  = 22025 
 SET  @intJobID    = 1470
 SET  @intJobRunLogID  = -1  
 SET  @intTestMode   = 1  
 SET  @intAuditMode  = 0  
 SET  @intTrackChanges = 0  
*/  
  
BEGIN TRY
  
SET @varStoredProc = 'sp_TCS_JobLogic_Starwood_P01_Payroll'   

 

  
/******************************************************************  
  Exclude Historic Data Items
*******************************************************************/  
SET @varLogMsg = 'Exclude Historic Data Items - Component Payee';


--UPDATE	DataIOComponentPayee
--		SET		mapErrorCode			= 70
--	FROM 
--	DataIOComponentPayee COMP
--		INNER JOIN
--			(
--				SELECT 
--					[mapRecordId], 
--					Rank() OVER 
--							(PARTITION BY [ClaimId]
--							ORDER BY BeginDate DESC) AS ActivityRank
--							FROM DataIOComponentPayee 
--							WHERE mapJobID = @intJobID AND mapClientID = @intClientID AND mapDirectionFlag = 0 AND	mapErrorCode IS NULL
--			) AS Latest
--		ON Latest.mapRecordId = COMP.mapRecordId
--		WHERE Latest.ActivityRank>1



  EXEC	sp_dp_LogDataProcessorState			@intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR





/******************************************************************  
  Header Record Mapping  
*******************************************************************/  
Set @varLogMsg = 'Header Record Mapping'   


SET @dteCurrentDate = CONVERT(varchar(10), GetDate(), 110)  
SET @dteBeginDate =   DATEADD(Day,-6,@dteCurrentDate)


INSERT INTO DataIOGeneric 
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
	@intJobID,															-- mapJobID  
	@intJobRunLogID,													-- mapJobRunLogID  
	0,																	-- mapDirectionFlag  
	@intSystemID,														-- mapSystemID  
	@intClientID,														-- mapClientID  
	'H',																-- mapRecordType  
	NULL,																-- mapActionCode  
	NULL,																-- mapErrorCode  
	'H',																-- KeyField1  
	'H',																-- KeyField2  
	'H',																-- KeyField3
	'H',																-- RecordType
	REPLACE(CONVERT(varchar(10), GetDate(), 110),'-',''),				-- Create Date
	REPLACE(CONVERT(varchar(10), @dteBeginDate, 110),'-',''),			-- ATP Begin Date
	REPLACE(CONVERT(varchar(10), GetDate(), 110),'-','')				-- ATP End Date
  


Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg   

/******************************************************************  
  Detail Record Mapping  
*******************************************************************/  
   
SET @varLogMsg = 'Detail Record Mapping'   
  
INSERT INTO  DataIOGeneric 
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
	Field16
)  
SELECT DISTINCT
	@intJobID,																					-- mapJobID  
	@intJobRunLogID,																			-- mapJobRunLogID  
	0,																							-- mapDirectionFlag  
	@intSystemID,																				-- mapSystemID  
	@intClientID,																				-- mapClientID  
	'D',																						-- mapRecordType  
	NULL,																						-- mapActionCode  
	NULL,											-- mapErrorCode  
	CL.MemberID,									-- KeyField1  
	CL.ClaimID,										-- KeyField2  
	CP.ClaimPaymentID,								-- KeyField3
	'D',											-- Field1
	MEM.SSN,										-- Field2
	CL.MemberID,									-- Field3
	NULL,											-- Field4
	IA.DivisionID,									-- Field5
	REPLACE(CONVERT(varchar(10), CI.DisabilityBeginDate, 110),'-',''),							-- Field6
	REPLACE(CONVERT(varchar(10), ISNULL(DATEADD(DAY,1,STD.UserEliminationPeriodEndDate),STD.PlanEliminationPeriodEndDate), 110),'-',''),	 	-- Field7
	REPLACE(CONVERT(varchar(10), CI.DisabilityCertifyEndDate, 110),'-',''),						-- Field8
	REPLACE(CONVERT(varchar(10), CP.PaymentPeriodBeginDate, 110),'-',''),						-- Field9
	REPLACE(CONVERT(varchar(10), CP.PaymentPeriodEndDate, 110),'-',''),							-- Field10
	CASE																						-- Field11
	WHEN COMPRef.ComponentCategoryCode='BEN' AND CP.PaymentPeriodBeginDate BETWEEN COMP.BeginDate and COMP.EndDate THEN 
			COMP.ComponentAmount
	
	ELSE 
		NULL	
	END,										
	CASE											-- Field12
	WHEN COMPRef.ComponentCategoryCode='OFF' AND CP.PaymentPeriodBeginDate BETWEEN COMP.BeginDate and COMP.EndDate THEN 
	ABS(COMP.ComponentAmount)

	ELSE 
		NULL	
	END,									
	NULL,											-- Field13
	CASE											-- Field14
	WHEN CPD.ComponentCode IN ('BB','PBB','RBB','MIN') OR COMPRef.ComponentCategoryCode='BEN' OR COMPRef.BasicBenefitIndicatorCode='Y' THEN
		SUM(CPD.ComponentAmount)
	ELSE
		NULL
	END,
	CASE 
	WHEN COMPRef.ComponentCategoryCode='OFF' OR COMPRef.ComponentCategoryCode='RED' THEN
		ABS(SUM(CPD.ComponentAmount))
	ELSE
		NULL
	END,
	NULL								

	FROM DataIOClaim CL
	LEFT JOIN DataIOClaimStatus CS  
		ON		CL.ClaimID = CS.ClaimID  AND CL.mapJobID = CS.mapJobID  AND	CL.mapDirectionFlag = CS.mapDirectionFlag  
	LEFT JOIN DataIOMember MEM
		ON		CL.MemberID = MEM.MemberID AND CL.mapJobID = MEM.mapJobID  AND CL.mapDirectionFlag = MEM.mapDirectionFlag  
	LEFT JOIN  DataIOClaimantInfo CI  
		ON		CL.ClaimID = CI.ClaimID  AND CL.mapJobID = CI.mapJobID  AND	CL.mapDirectionFlag = CI.mapDirectionFlag  
	LEFT JOIN DataIOComponentPayee COMP    
		ON CL.ClaimID = COMP.ClaimID   AND CL.mapJobID = COMP.mapJobID  AND	CL.mapDirectionFlag = COMP.mapDirectionFlag  AND COMP.mapErrorCode IS NULL
	LEFT JOIN basComponentRefTable COMPRef    
		ON COMP.ComponentCode = COMPRef.ComponentCode AND CL.mapJobID = COMPRef .mapJobID  
	LEFT JOIN DataIOIndividualAgreement IA    
		ON CL.ClaimID = IA.ClaimID   AND CL.mapJobID = IA.mapJobID  AND	CL.mapDirectionFlag = IA.mapDirectionFlag  
	INNER JOIN  DataIOSTDClaimCoverage STD  
		ON		CL.ClaimID = STD.ClaimID  AND CL.mapJobID = STD.mapJobID  AND	CL.mapDirectionFlag = STD.mapDirectionFlag  
	INNER JOIN  DataIOClaimPayment CP
		ON		COMP.ClaimID = CP.ClaimID  AND COMP.PaymentTypeCode = CP.PaymentTypeCode   AND CL.mapJobID = CP.mapJobID  AND	CL.mapDirectionFlag = CP.mapDirectionFlag  
	INNER JOIN  DataIOClaimPaymentDetail CPD
		ON		CP.ClaimPaymentID  = CPD.ClaimPaymentID  AND CP.mapJobID = CPD.mapJobID  AND CP.mapDirectionFlag = CPD.mapDirectionFlag  
 
	WHERE
		CL.mapJobID = @intJobID AND CL.mapDirectionFlag = 0  AND CL.mapErrorCode IS NULL
	AND 
		CP.ClaimPaymentRecordCreateTimeStamp BETWEEN @dteBeginDate AND GetDate()
	GROUP BY
		CL.MemberID,
		CL.ClaimID,
		MEM.SSN,										
		IA.DivisionID,									
		CI.DisabilityBeginDate,						
		STD.UserEliminationPeriodEndDate,
		STD.PlanEliminationPeriodEndDate,
		CI.DisabilityCertifyEndDate,
		CP.ClaimPaymentID,					
		CP.PaymentPeriodBeginDate,					
		CP.PaymentPeriodEndDate,
		COMPRef.ComponentCategoryCode,
		COMPRef.BasicBenefitIndicatorCode,
		COMP.BeginDate,
		COMP.EndDate,
		COMP.ComponentAmount,
		CPD.ComponentCode

SET @nDetailRecordCount=@@ROWCOUNT

EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg   
  




/******************************************************************  
  Perform Calculations
*******************************************************************/  
   
SET @varLogMsg = 'Detail Record Calculations'   
  
UPDATE DataIOGeneric 
SET 
Field13  = CAST(ISNULL(Field11,0) AS DECIMAL(11,2))-CAST(ISNULL(Field12,0) AS DECIMAL(11,2)),
Field16 = CAST(ISNULL(Field14,0) AS DECIMAL(11,2))-CAST(ISNULL(Field15,0) AS DECIMAL(11,2))
WHERE
mapJobID = @intJobID AND mapDirectionFlag = 0  AND mapErrorCode IS NULL

EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 






























/******************************************************************  
  Trailer Record Mapping  
*******************************************************************/  
Set @varLogMsg = 'Trailer Record Mapping'   


INSERT INTO DataIOGeneric (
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
	@intJobID,										-- mapJobID  
	@intJobRunLogID,								-- mapJobRunLogID  
	0,												-- mapDirectionFlag  
	@intSystemID,									-- mapSystemID  
	@intClientID,									-- mapClientID  
	'T',											-- mapRecordType  
	NULL,											-- mapActionCode  
	NULL,											-- mapErrorCode  
	'T',											-- KeyField1  
	'T',											-- KeyField2  
	'T',											-- KeyField3
	'T',											-- RecordType
	REPLACE(STR(@nDetailRecordCount, 5), ' ', '0')	-- Number of Records


EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg   
 

  
END TRY
  


BEGIN CATCH 

			--Get the SP Name
			SELECT @varSPName = OBJECT_NAME(@@PROCID)

			-- Store the Error Message in the var
			SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)
			
			--This will Raise the Error with the SP Name :: Error Message Set Above
			SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
			
			/*************************************************************************
				Log Error and Conclude Job Logging to mapDataProcessorMonitor
			*************************************************************************/
			EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0
			
			
			RAISERROR(@varMessage, 16, 1)

END CATCH
END

go
dba.stagetodbo
go
