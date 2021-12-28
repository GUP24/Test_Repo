CREATE PROCEDURE [STAGE].[sp_TCS_JobLogic_Starwood_P01_Payro_2]  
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
   
SET @varLogMsg = 'Detail Record Mapping';
  
--First create a CTE and store the payment amonts

WITH PaymentAmounts(ClaimID,ClaimPaymentID,PaymentPeriodBeginDate,PaymentPeriodEndDate, GrossWeeklyBenefit,WeeklyOffSet,GrossBenefitForPeriod,PeriodOffSet) AS 
(
SELECT
	CL.ClaimID,		
	CP.ClaimPaymentID,								
	REPLACE(CONVERT(varchar(10), CP.PaymentPeriodBeginDate, 110),'-',''),					
	REPLACE(CONVERT(varchar(10), CP.PaymentPeriodEndDate, 110),'-',''),						
	CASE																					
	WHEN COMPRef.ComponentCategoryCode='BEN'  THEN 
			COMP.ComponentAmount
	END,										
	CASE										
	WHEN COMPRef.ComponentCategoryCode='OFF'  THEN 
		COMP.ComponentAmount
	END,									
		CASE											-- Field14
	WHEN CPD.ComponentCode IN ('BB','PBB','RBB','MIN') OR COMPRef.ComponentCategoryCode='BEN' OR COMPRef.BasicBenefitIndicatorCode='Y' THEN
		CPD.ComponentAmount
	END,
	CASE 
	WHEN COMPRef.ComponentCategoryCode='OFF' OR COMPRef.ComponentCategoryCode='RED' THEN
		CPD.ComponentAmount
	END
		

	FROM DataIOClaim CL
	LEFT JOIN DataIOComponentPayee COMP    
		ON CL.ClaimID = COMP.ClaimID   AND CL.mapJobID = COMP.mapJobID  AND	CL.mapDirectionFlag = COMP.mapDirectionFlag  AND COMP.mapErrorCode IS NULL
	LEFT JOIN basComponentRefTable COMPRef    
		ON COMP.ComponentCode = COMPRef.ComponentCode AND CL.mapJobID = COMPRef .mapJobID  
	INNER JOIN  DataIOClaimPayment CP
		ON		COMP.ClaimID = CP.ClaimID  AND COMP.PaymentTypeCode = CP.PaymentTypeCode   AND CL.mapJobID = CP.mapJobID  AND	CL.mapDirectionFlag = CP.mapDirectionFlag  AND CP.PaymentPeriodBeginDate BETWEEN COMP.BeginDate and COMP.EndDate  
	LEFT JOIN  DataIOClaimPaymentDetail CPD
		ON		CP.ClaimPaymentID  = CPD.ClaimPaymentID  AND COMP.ComponentCode = CPD.ComponentCode AND CP.mapJobID = CPD.mapJobID  AND CP.mapDirectionFlag = CPD.mapDirectionFlag  
 
	WHERE
		CL.mapJobID = @intJobID AND CL.mapDirectionFlag = 0  AND CL.mapErrorCode IS NULL
	AND 
		CP.ClaimPaymentRecordCreateTimeStamp BETWEEN @dteBeginDate AND GetDate()
	
)


INSERT INTO  DataIOGeneric 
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
	Field16
)  
SELECT DISTINCT
	@intJobID,																																-- mapJobID  
	@intJobRunLogID,																														-- mapJobRunLogID  
	0,																																		-- mapDirectionFlag  
	@intSystemID,																															-- mapSystemID  
	@intClientID,																															-- mapClientID  
	'D',																																	-- mapRecordType  
	CL.MemberID,																															-- KeyField1  
	PAY.ClaimID,																															-- KeyField2  
	PAY.ClaimPaymentID,																														-- KeyField3
	'D',
	MEM.SSN,																																-- Field1
	CL.MemberID,																															-- Field2
	NULL,																																	-- Field3
	IA.DivisionID,	
	REPLACE(CONVERT(varchar(10), CI.DisabilityBeginDate, 110),'-',''),																		-- Field5
	REPLACE(CONVERT(varchar(10), ISNULL(DATEADD(DAY,1,STD.UserEliminationPeriodEndDate),STD.PlanEliminationPeriodEndDate), 110),'-',''),	-- Field6
	REPLACE(CONVERT(varchar(10), CI.DisabilityCertifyEndDate, 110),'-',''),																	-- Field7
	REPLACE(CONVERT(varchar(10), PAY.PaymentPeriodBeginDate, 110),'-',''),																	-- Field8
	REPLACE(CONVERT(varchar(10), PAY.PaymentPeriodEndDate, 110),'-',''),																	-- Field9
	SUM(PAY.GrossWeeklyBenefit)	,																												-- Field10
	SUM(ABS(PAY.WeeklyOffset)),																														-- Field11
	SUM(ISNULL(PAY.GrossWeeklyBenefit,0)-ABS(ISNULL(PAY.WeeklyOffset,0)))	,																								-- Field13
	SUM(PAY.GrossBenefitForPeriod)	,																											-- Field14
	SUM(ABS(PAY.PeriodOffset))	,																														
	SUM(ISNULL(PAY.GrossBenefitForPeriod,0)-ABS(ISNULL(PAY.PeriodOffSet,0)))	
	FROM DataIOClaim CL
	INNER JOIN PaymentAmounts PAY
		ON		CL.ClaimID = PAY.ClaimID  AND CL.mapJobID = @intJobId  AND CL.mapDirectionFlag = 0
	LEFT JOIN DataIOMember MEM
		ON		CL.MemberID = MEM.MemberID AND CL.mapJobID = MEM.mapJobID  AND CL.mapDirectionFlag = MEM.mapDirectionFlag  
	LEFT JOIN  DataIOClaimantInfo CI  
		ON		CL.ClaimID = CI.ClaimID  AND CL.mapJobID = CI.mapJobID  AND	CL.mapDirectionFlag = CI.mapDirectionFlag  
	
	LEFT JOIN DataIOIndividualAgreement IA    
		ON CL.ClaimID = IA.ClaimID   AND CL.mapJobID = IA.mapJobID  AND	CL.mapDirectionFlag = IA.mapDirectionFlag  
	INNER JOIN  DataIOSTDClaimCoverage STD  
		ON		CL.ClaimID = STD.ClaimID  AND CL.mapJobID = STD.mapJobID  AND	CL.mapDirectionFlag = STD.mapDirectionFlag  
GROUP BY
		CL.MemberID,
		PAY.ClaimID,				
		MEM.SSN,										
		IA.DivisionID,									
		CI.DisabilityBeginDate,						
		STD.UserEliminationPeriodEndDate,
		STD.PlanEliminationPeriodEndDate,
		CI.DisabilityCertifyEndDate,
		PAY.ClaimPaymentID,					
		PAY.PaymentPeriodBeginDate,					
		PAY.PaymentPeriodEndDate
	

SET @nDetailRecordCount=@@ROWCOUNT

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
