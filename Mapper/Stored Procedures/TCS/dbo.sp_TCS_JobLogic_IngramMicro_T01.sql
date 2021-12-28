CREATE PROCEDURE stage.sp_TCS_JobLogic_IngramMicro_T01 
( 
	@intEmployersID   as int, 
	@intJobsID      as int, 
	@intLogLoadID    as int, 
	@intTestMode    as int,
	@intAuditMode  as int, 
	@intTrackChanges as int 
) 
 
AS 
 
/****************************************************************** 
Purpose :	This Proc will run job-specific logic for Ingram Micro 
 
Returns :   None 
 
Authors :	Jeremy Gannaway			  10/29/2010 
 
History:	Jeremy Gannaway			  03/15/2011
				- Added logic to convert Deduction Amounts from Bi-Weekly to Weekly
			Jeremy Gannaway			  04/09/2011
				- Converted the @deductions table variable to a temporary table to
				  improve performance	
 
Notes: 
 
Sample: 
 
DECLARE @intEmployersID  int 
DECLARE @intJobsID   int 
DECLARE @intLogLoadID  int 
DECLARE @intTestMode  int 
DECLARE @intAuditMode int
DECLARE @intTrackChanges int 
 
SET  @intEmployersID  = 20002 
SET  @intJobsID    = 1401 
SET  @intLogLoadID   = -1 
SET  @intTestMode   = 1 
SET  @intAuditMode = 0
SET  @intTrackChanges = 0 
 
EXEC  [dbo].[sp_TCS_JobLogic_IngramMicro_T01]  @intEmployersID, 
										  @intJobsID, 
										  @intLogLoadID, 
										  @intTestMode,
										  @intAuditMode,
										  @intTrackChanges 
*******************************************************************/ 
 
DECLARE @intError    int 
DECLARE @varMessage    varchar(255) 
DECLARE @varSPName    varchar(50) 
DECLARE @varStoredProc   varchar(200) 
DECLARE @varLogMsg    varchar(200) 

DECLARE @customerNumber varchar(25) 
DECLARE @customerName varchar(100)
DECLARE @currentDate datetime

SET NOCOUNT ON 
 
SET @varStoredProc = 'sp_TCS_JobLogic_IngramMicro_T01' 
SET @customerNumber = '330949603'
--SET @customerName = 'Ingram Micro Inc.' 
--SET @currentDate = GetDate() 

/***************************************************************************** 
 TCS Mapping - STD Coverage Record Creation 
******************************************************************************/ 
SET @varLogMsg = 'TCS Mapping - STD Coverage Record Creation' 

INSERT INTO DataOutTCSCoverage
(
	mapEmployersID,
	mapJobsID,
	mapFileLoadLogID,
	RecordType,
	EmployeeID,
	Product,
	Policy,
	Division,
	PolicyEligibilityGroupClass,
	Choice,
	EffectiveDateofEmployeeCoverage,
	CoverageTerminationDate,
	Earnings,
	EarningsPeriod,
	EmployeePostTaxContribution		
)
SELECT DISTINCT
	@intEmployersID,										--mapEmployersID
	@intJobsID,												--mapJobsID
	@intLogLoadID,											--mapFileLoadLogID
	'03',													--RecordType	
	DI.Field29,												--EmployeeID
	'0031',													--Product
	'00933661',												--Policy
	NULL,													--Division
	CASE													--PEG
		WHEN DI.Field25 = 'STD' AND DI.Field51 = 'Y' THEN '001'
		WHEN DI.Field25 = 'STD' THEN '002'
	END,
	'01',													--Choice
	CASE	 												--EffectiveDateofEmployeeCoverage
		WHEN DateDiff(d, Convert(DateTime,'01/01/2011'), Convert(DateTime, DI.Field23)) < 0	THEN '01/01/2011'		 
		ELSE CONVERT(varchar,CONVERT(datetime, DI.Field23), 101)
	END,	
	CONVERT(varchar,CONVERT(datetime, DI.Field24), 101),	--CoverageTerminationDate
	REPLACE(STR(REPLACE(CONVERT(DECIMAL(10,2),ROUND(CONVERT(DECIMAL(12,4), CONVERT(MONEY, DI.Field20)/100)/52,2)),'.',''),8), ' ', '0'),					--Earnings	
	'WK ',													--EarningsPeriod
	'000000'												--EmployeePostTaxContribution
FROM DataInGenericXL DI
WHERE DI.mapEmployersID = @intEmployersID
	AND DI.mapJobsID = @intJobsID
	AND DI.Field23 IS NOT NULL

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END
	
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 		 

/***************************************************************************** 
 TCS Mapping - LTD Coverage Record Creation
******************************************************************************/ 
SET @varLogMsg = 'TCS Mapping - LTD Coverage Record Creation' 

INSERT INTO DataOutTCSCoverage
(
	mapEmployersID,
	mapJobsID,
	mapFileLoadLogID,
	RecordType,	
	EmployeeID,
	Product,
	Policy,
	Division,
	PolicyEligibilityGroupClass,
	Choice,
	EffectiveDateofEmployeeCoverage,
	CoverageTerminationDate,
	Earnings,
	EarningsPeriod,
	EmployeePostTaxContribution		
)
SELECT DISTINCT
	@intEmployersID,										--mapEmployersID
	@intJobsID,												--mapJobsID
	@intLogLoadID,											--mapFileLoadLogID
	'03',													--RecordType	
	DI.Field29,												--EmployeeID
	CASE													--Product
		WHEN DI.Field51 = 'Y' THEN '0038'
		WHEN DI.Field51 = 'N' OR DI.Field51 IS NULL OR DI.Field51 = ' ' THEN '0015'
	END,													
	'00933661',												--Policy
	CASE													--Division
		WHEN DI.Field51 = 'Y' THEN '0500'
	END,
	CASE													--PEG
		WHEN DI.Field51 = 'Y' THEN '001'
		WHEN DI.Field51 = 'N' OR DI.Field51 IS NULL OR DI.Field51 = ' ' THEN '002'
	END,
	CASE													--Choice
		WHEN DI.Field51 = 'Y' THEN '01'
		WHEN DI.Field51 = 'N' OR DI.Field51 IS NULL OR DI.Field51 = ' ' THEN 
			CASE
				WHEN DI.Field28 = 'BASE' THEN '01'
				WHEN DI.Field28 = 'BUYUP' THEN '02'
			END
	END,
	CASE	 												--EffectiveDateofEmployeeCoverage
		WHEN DateDiff(d, Convert(DateTime,'01/01/2011'), Convert(DateTime, DI.Field26)) < 0	THEN '01/01/2011'		 
		ELSE CONVERT(varchar,CONVERT(datetime, DI.Field26), 101)
	END,	
	CONVERT(varchar,CONVERT(datetime, DI.Field27), 101),	--CoverageTerminationDate
	REPLACE(STR(REPLACE(CONVERT(DECIMAL(10,2),ROUND(CONVERT(DECIMAL(12,4), CONVERT(MONEY, DI.Field20)/100)/12,2)),'.',''),8), ' ', '0'),					--Earnings	
	'MO ',													--EarningsPeriod
	CASE													--EmployeePostTaxContribution
		WHEN DI.Field51 = 'Y' THEN '000000'
	END
FROM DataInGenericXL DI
WHERE DI.mapEmployersID = @intEmployersID
	AND DI.mapJobsID = @intJobsID
	AND DI.Field26 IS NOT NULL

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END
						
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 		

/***************************************************************************** 
 TCS Mapping - DBL (NY) Policy Creation
******************************************************************************/ 
SET @varLogMsg = 'TCS Mapping - DBL (NY) Policy Creation' 

INSERT INTO DataOutTCSCoverage
(
	mapEmployersID,
	mapJobsID,
	mapFileLoadLogID,
	RecordType,	
	EmployeeID,
	Product,
	Policy,
	Division,
	PolicyEligibilityGroupClass,
	Choice,
	EffectiveDateofEmployeeCoverage,
	CoverageTerminationDate,
	Earnings,
	EarningsPeriod,
	EmployeePostTaxContribution		
)
SELECT DISTINCT
	@intEmployersID,										--mapEmployersID
	@intJobsID,												--mapJobsID
	@intLogLoadID,											--mapFileLoadLogID
	'03',													--RecordType	
	DI.Field29,												--EmployeeID
	'0008',													--Product													
	'00933662',												--Policy
	'0007',													--Division
	'001',													--PEG
	'01',													--Choice
	CASE	 												--EffectiveDateofEmployeeCoverage
		WHEN DI.Field23 IS NULL THEN
			CASE
				WHEN DateDiff(d, Convert(DateTime,'01/01/2011'), Convert(DateTime, DI.Field57)) < 0	THEN '01/01/2011'		 
				ELSE CONVERT(varchar,CONVERT(datetime, DI.Field57), 101)
			END
		ELSE
			CASE
				WHEN DateDiff(d, Convert(DateTime,'01/01/2011'), Convert(DateTime, DI.Field23)) < 0	THEN '01/01/2011'		 
				ELSE CONVERT(varchar,CONVERT(datetime, DI.Field23), 101)
			END		
	END,	
	NULL,													--CoverageTerminationDate
	REPLACE(STR(REPLACE(CONVERT(DECIMAL(10,2),ROUND(CONVERT(DECIMAL(12,4), CONVERT(MONEY, DI.Field20)/100)/52,2)),'.',''),8), ' ', '0'),					--Earnings	
	'WK ',													--EarningsPeriod
	'041000'												--EmployeePostTaxContribution
FROM DataInGenericXL DI
WHERE DI.mapEmployersID = @intEmployersID
	AND DI.mapJobsID = @intJobsID
	AND DI.Field22 = 'NY'

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END
	
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 

/***************************************************************************** 
 TCS Coverage Mapping
******************************************************************************/ 

	/*************************************************************************
	 Division Mapping
	**************************************************************************/ 
	SET @varLogMsg = 'Coverage Mapping - Division'   	
	
	UPDATE DOC
	SET Division = c.Division
	FROM DataOutTCSCoverage DOC
		INNER JOIN DataInGenericXL DI
			ON DI.mapEmployersID = DOC.mapEmployersID
			AND DI.mapJobsID = DOC.mapJobsID
			AND DI.Field29 = DOC.EmployeeID
		INNER JOIN carIngramMicroTCSMapping c
			ON DI.Field42 = Location
	WHERE DOC.mapEmployersID = @intEmployersID
		AND DOC.mapJobsID = @intJobsID
		AND DOC.Product IN ('0031','0015')
		AND DOC.Division IS NULL
		
	IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 
	
	/************************************************************************* 
	 EEPTC Mapping
	**************************************************************************/ 
	SET @varLogMsg = 'Coverage Mapping - EEPTC Mapping'   	
	
	UPDATE DOC
	SET EmployeePostTaxContribution = CASE
		WHEN Choice = '01' THEN '000000'
		WHEN Choice = '02' THEN '099999'
	END
	FROM DataOutTCSCoverage DOC
		INNER JOIN DataInGenericXL DI
			ON DI.mapEmployersID = DOC.mapEmployersID
			AND DI.mapJobsID = DOC.mapJobsID
			AND DI.Field29 = DOC.EmployeeID		
	WHERE DOC.mapEmployersID = @intEmployersID
		AND DOC.mapJobsID = @intJobsID
		AND DOC.Product IN ('0015')
		
	IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 	
	
/***************************************************************************** 
 TCS FMLA1 Mapping
******************************************************************************/ 

	/************************************************************************* 
	 EmployeeWorkEmail
	**************************************************************************/ 
	SET @varLogMsg = 'FMLA1 Mapping - EmployeeWorkEmail' 
		
	UPDATE FMLA1
	SET EmployeeWorkEmail = c.EmployeeWorkEmail
	FROM DataOutTCSFMLA1 FMLA1
		INNER JOIN DataInGenericXL DI
			ON DI.mapEmployersID = FMLA1.mapEmployersID
				AND DI.mapJobsID = FMLA1.mapJobsID
				AND DI.Field29 = FMLA1.EmployeeID
		INNER JOIN carIngramMicroTCSMapping c
			ON DI.Field42 = Location
	WHERE FMLA1.mapEmployersID = @intEmployersID
			AND FMLA1.mapJobsID = @intJobsID	
			
	IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END
		
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 	

/***************************************************************************** 
 TCS FMLA2 Mapping
******************************************************************************/ 

	/************************************************************************* 
	 FMLA2 Mapping - OfficeName
	**************************************************************************/ 
	SET @varLogMsg = 'FMLA2 Mapping - OfficeName' 
		
	UPDATE FMLA2
	SET OfficeName = c.OfficeName
	FROM DataOutTCSFMLA2 FMLA2
		INNER JOIN DataInGenericXL DI
			ON DI.mapEmployersID = FMLA2.mapEmployersID
				AND DI.mapJobsID = FMLA2.mapJobsID
				AND DI.Field29 = FMLA2.EmployeeID
		INNER JOIN carIngramMicroTCSMapping c
			ON DI.Field42 = Location
	WHERE FMLA2.mapEmployersID = @intEmployersID
			AND FMLA2.mapJobsID = @intJobsID	
	
	IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END
		
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 	

	/************************************************************************* 
	 FMLA2 Mapping - ReportingGroup
	**************************************************************************/ 
	SET @varLogMsg = 'FMLA2 Mapping - ReportingGroup' 
		
	UPDATE FMLA2
	SET ReportingGroup = c.ReportingGroup
	FROM DataOutTCSFMLA2 FMLA2
		INNER JOIN DataInGenericXL DI
			ON DI.mapEmployersID = FMLA2.mapEmployersID
				AND DI.mapJobsID = FMLA2.mapJobsID
				AND DI.Field29 = FMLA2.EmployeeID
		INNER JOIN carIngramMicroTCSMapping c
			ON DI.Field42 = Location
	WHERE FMLA2.mapEmployersID = @intEmployersID
			AND FMLA2.mapJobsID = @intJobsID	
	
	IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END
		
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 	

/***************************************************************************** 
 TCS Deduction Mapping
******************************************************************************/ 
SET @varLogMsg = 'TCS Deduction Mapping' 
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 

	/************************************************************************* 
	 Build Temp Table for Deduction Mapping
	**************************************************************************/ 
	SET @varLogMsg = 'Build Temp Table for Deduction Mapping' 
	
	CREATE TABLE #deductions
	( 
		Priority int,
		EmployeeID varchar(24), 
		Type varchar(15),
		Amount varchar(15),
		MinPriority int
	)

	--Deduction 1
	INSERT INTO #deductions	(EmployeeID, Type, Amount )
	SELECT DI.Field29, DI.Field61, DI.Field62
	FROM DataInGenericXL DI
	WHERE DI.mapJobsID = @intJobsID
		AND DI.mapEmployersID = @intEmployersID		
		
	--Deduction 2
	INSERT INTO #deductions	(EmployeeID, Type, Amount )
	SELECT DI.Field29, DI.Field68, DI.Field69
	FROM DataInGenericXL DI
	WHERE DI.mapJobsID = @intJobsID
		AND DI.mapEmployersID = @intEmployersID	
		
	
	--Deduction 3
	INSERT INTO #deductions	(EmployeeID, Type, Amount )
	SELECT DI.Field29, DI.Field75, DI.Field76
	FROM DataInGenericXL DI
	WHERE DI.mapJobsID = @intJobsID
		AND DI.mapEmployersID = @intEmployersID	
		
	
	--Deduction 4
	INSERT INTO #deductions	(EmployeeID, Type, Amount )
	SELECT DI.Field29, DI.Field82, DI.Field83
	FROM DataInGenericXL DI
	WHERE DI.mapJobsID = @intJobsID
		AND DI.mapEmployersID = @intEmployersID	
		
	
	--Deduction 5
	INSERT INTO #deductions	(EmployeeID, Type, Amount )
	SELECT DI.Field29, DI.Field89, DI.Field90
	FROM DataInGenericXL DI
	WHERE DI.mapJobsID = @intJobsID
		AND DI.mapEmployersID = @intEmployersID	
		
	
	--Deduction 6
	INSERT INTO #deductions	(EmployeeID, Type, Amount )
	SELECT DI.Field29, DI.Field96, DI.Field97
	FROM DataInGenericXL DI
	WHERE DI.mapJobsID = @intJobsID
		AND DI.mapEmployersID = @intEmployersID	
		
	
	--Deduction 7
	INSERT INTO #deductions	(EmployeeID, Type, Amount )
	SELECT DI.Field29, DI.Field103, DI.Field104
	FROM DataInGenericXL DI
	WHERE DI.mapJobsID = @intJobsID
		AND DI.mapEmployersID = @intEmployersID	
		
	
	--Deduction 8
	INSERT INTO #deductions	(EmployeeID, Type, Amount )
	SELECT DI.Field29, DI.Field110, DI.Field111
	FROM DataInGenericXL DI
	WHERE DI.mapJobsID = @intJobsID
		AND DI.mapEmployersID = @intEmployersID	
		
	
	--Deduction 9
	INSERT INTO #deductions	(EmployeeID, Type, Amount )
	SELECT DI.Field29, DI.Field117, DI.Field118
	FROM DataInGenericXL DI
	WHERE DI.mapJobsID = @intJobsID
		AND DI.mapEmployersID = @intEmployersID	
		
	
	--Deduction 10
	INSERT INTO #deductions	(EmployeeID, Type, Amount )
	SELECT DI.Field29, DI.Field124, DI.Field125
	FROM DataInGenericXL DI
	WHERE DI.mapJobsID = @intJobsID
		AND DI.mapEmployersID = @intEmployersID	
		
	
	--Deduction 11
	INSERT INTO #deductions	(EmployeeID, Type, Amount )
	SELECT DI.Field29, DI.Field131, DI.Field132
	FROM DataInGenericXL DI
	WHERE DI.mapJobsID = @intJobsID
		AND DI.mapEmployersID = @intEmployersID	
		
	
	--Deduction 12
	INSERT INTO #deductions	(EmployeeID, Type, Amount )
	SELECT DI.Field29, DI.Field138, DI.Field139
	FROM DataInGenericXL DI
	WHERE DI.mapJobsID = @intJobsID
		AND DI.mapEmployersID = @intEmployersID	
		
	
	--Deduction 13
	INSERT INTO #deductions	(EmployeeID, Type, Amount )
	SELECT DI.Field29, DI.Field145, DI.Field146
	FROM DataInGenericXL DI
	WHERE DI.mapJobsID = @intJobsID
		AND DI.mapEmployersID = @intEmployersID	
		
	
	--Deduction 14
	INSERT INTO #deductions	(EmployeeID, Type, Amount )
	SELECT DI.Field29, DI.Field152, DI.Field153
	FROM DataInGenericXL DI
	WHERE DI.mapJobsID = @intJobsID
		AND DI.mapEmployersID = @intEmployersID	
		
	
	--Deduction 15
	INSERT INTO #deductions	(EmployeeID, Type, Amount )
	SELECT DI.Field29, DI.Field159, DI.Field160
	FROM DataInGenericXL DI
	WHERE DI.mapJobsID = @intJobsID
		AND DI.mapEmployersID = @intEmployersID	
		
	
	--Deduction 16
	INSERT INTO #deductions	(EmployeeID, Type, Amount )
	SELECT DI.Field29, DI.Field166, DI.Field167
	FROM DataInGenericXL DI
	WHERE DI.mapJobsID = @intJobsID
		AND DI.mapEmployersID = @intEmployersID	
		
	
	--Deduction 17
	INSERT INTO #deductions	(EmployeeID, Type, Amount )
	SELECT DI.Field29, DI.Field173, DI.Field174
	FROM DataInGenericXL DI
	WHERE DI.mapJobsID = @intJobsID
		AND DI.mapEmployersID = @intEmployersID	
		
	
	--Deduction 18
	INSERT INTO #deductions	(EmployeeID, Type, Amount )
	SELECT DI.Field29, DI.Field180, DI.Field181
	FROM DataInGenericXL DI
	WHERE DI.mapJobsID = @intJobsID
		AND DI.mapEmployersID = @intEmployersID	
		
	
	--Deduction 19
	INSERT INTO #deductions	(EmployeeID, Type, Amount )
	SELECT DI.Field29, DI.Field187, DI.Field188
	FROM DataInGenericXL DI
	WHERE DI.mapJobsID = @intJobsID
		AND DI.mapEmployersID = @intEmployersID	
		
	
	--Deduction 20
	INSERT INTO #deductions	(EmployeeID, Type, Amount )
	SELECT DI.Field29, DI.Field194, DI.Field195
	FROM DataInGenericXL DI
	WHERE DI.mapJobsID = @intJobsID
		AND DI.mapEmployersID = @intEmployersID	
		
	
	--Deduction 21
	INSERT INTO #deductions	(EmployeeID, Type, Amount )
	SELECT DI.Field29, DI.Field201, DI.Field202
	FROM DataInGenericXL DI
	WHERE DI.mapJobsID = @intJobsID
		AND DI.mapEmployersID = @intEmployersID	
		
	
	--Deduction 22
	INSERT INTO #deductions	(EmployeeID, Type, Amount )
	SELECT DI.Field29, DI.Field208, DI.Field209
	FROM DataInGenericXL DI
	WHERE DI.mapJobsID = @intJobsID
		AND DI.mapEmployersID = @intEmployersID	
		
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 2, -1, @@ERROR 

	IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

	/************************************************************************* 
	 Map Values in Temp Table
	**************************************************************************/ 	
	SET @varLogMsg = 'Map Values in Temp Table' 
	
	DELETE FROM #deductions WHERE Amount IS NULL

	UPDATE #deductions
	SET Type = CASE
		WHEN Type = 'MED PRE' THEN 'PREMED'
		WHEN Type = 'DNTL PRE' THEN 'PREDEN'
		WHEN Type = 'VSN PRE' THEN 'PREVIS'
		WHEN Type = 'MED POST' THEN 'HLTH'
		WHEN Type = 'DNTL POST' THEN 'DENTAL'
		WHEN Type = 'VSN POST' THEN 'VISION'
		WHEN Type = 'LTD POST' THEN 'MISCON'
		WHEN Type = 'LIFE POST' THEN 'LIFE'
		WHEN Type = 'ADD POST' THEN 'ADD'
		WHEN Type = 'ADD PRE' THEN 'PREADD'
		WHEN Type = 'CLIF POST' THEN 'ISDLIF'
		WHEN Type = 'LIFE PRE' THEN 'PRELIF'
		WHEN Type = 'LTD PRE' THEN 'PREMSC'
		WHEN Type = 'OTHER POST' THEN 'MISCON'
		WHEN Type = 'OTHER PRE' THEN 'PREMSC'
		WHEN Type = 'SADD POST' THEN 'GSADD'
		WHEN Type = 'SADD PRE' THEN 'PREGSA'
		WHEN Type = 'SLIF POST' THEN 'GSSLIF'
	END
	FROM #deductions

	DELETE FROM #deductions WHERE Type IS NULL
							
	UPDATE #deductions
	SET Priority = CASE
		WHEN Type = 'PREMED' THEN 1
		WHEN Type = 'PREDEN' THEN 2
		WHEN Type = 'PREVIS' THEN 3
		WHEN Type = 'HLTH' THEN 4
		WHEN Type = 'DENTAL' THEN 5
		WHEN Type = 'VISION' THEN 6
		WHEN Type = 'MISCON' THEN 7
		WHEN Type = 'LIFE' THEN 8
		WHEN Type = 'ADD' THEN 9
		WHEN Type = 'PREADD' THEN 10
		WHEN Type = 'ISDLIF' THEN 11
		WHEN Type = 'PRELIF' THEN 12
		WHEN Type = 'PREMSC' THEN 13
		WHEN Type = 'MISCON' THEN 14
		WHEN Type = 'PREMSC' THEN 15
		WHEN Type = 'GSADD' THEN 16
		WHEN Type = 'PREGSA' THEN 17
		WHEN Type = 'GSSLIF' THEN 18	
	END
	FROM #deductions
	
	--Convert BiWeekly Amounts to Weekly Amounts
	UPDATE #deductions
	SET Amount = (CONVERT(DECIMAL(9,2), (CONVERT(MONEY, Amount))*26/(100.00*52)))
	FROM #deductions
	
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 2, -1, @@ERROR 

	IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END
		
	/************************************************************************* 
	 Map 1st Priority Deductions
	**************************************************************************/ 	
	SET @varLogMsg = 'Map 1st Priority Deductions' 
	
	UPDATE d
	SET MinPriority = dd.mp
	FROM #deductions d
		INNER JOIN (SELECT EmployeeID, MIN(Priority) as mp FROM #deductions GROUP BY EmployeeID) dd
			ON dd.EmployeeID = d.EmployeeID

	UPDATE DOD
	SET DeductionType1 = d.Type,
		DeductionAmount1 = REPLACE(STR(REPLACE(d.Amount,'.',''),9), ' ', '0'),
		DeductionPeriod1 = 'WK '
	FROM #deductions d
		INNER JOIN DataOutTCSDeduction DOD
			ON DOD.EmployeeID = d.EmployeeID
			AND DOD.mapJobsID = @intJobsID
	WHERE d.Priority = d.MinPriority

	DELETE FROM #deductions 
	WHERE Priority = MinPriority
	
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 2, -1, @@ERROR 

	IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END
	
	/************************************************************************* 
	 Map 2nd Priority Deductions
	**************************************************************************/ 	
	SET @varLogMsg = 'Map 2nd Priority Deductions' 
	
	UPDATE d
	SET MinPriority = dd.mp
	FROM #deductions d
		INNER JOIN (SELECT EmployeeID, MIN(Priority) as mp FROM #deductions GROUP BY EmployeeID) dd
			ON dd.EmployeeID = d.EmployeeID

	UPDATE DOD
	SET DeductionType2 = d.Type,
		DeductionAmount2 = REPLACE(STR(REPLACE(d.Amount,'.',''),9), ' ', '0'),
		DeductionPeriod2 = 'WK '
	FROM #deductions d
		INNER JOIN DataOutTCSDeduction DOD
			ON DOD.EmployeeID = d.EmployeeID
			AND DOD.mapJobsID = @intJobsID
	WHERE d.Priority = d.MinPriority

	DELETE FROM #deductions 
	WHERE Priority = MinPriority
	
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 2, -1, @@ERROR 	

	IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

	/************************************************************************* 
	 Map 3rd Priority Deductions
	**************************************************************************/ 	
	SET @varLogMsg = 'Map 3rd Priority Deductions' 
	
	UPDATE d
	SET MinPriority = dd.mp
	FROM #deductions d
		INNER JOIN (SELECT EmployeeID, MIN(Priority) as mp FROM #deductions GROUP BY EmployeeID) dd
			ON dd.EmployeeID = d.EmployeeID

	UPDATE DOD
	SET DeductionType3 = d.Type,
		DeductionAmount3 = REPLACE(STR(REPLACE(d.Amount,'.',''),9), ' ', '0'),
		DeductionPeriod3 = 'WK '
	FROM #deductions d
		INNER JOIN DataOutTCSDeduction DOD
			ON DOD.EmployeeID = d.EmployeeID
			AND DOD.mapJobsID = @intJobsID
	WHERE d.Priority = d.MinPriority

	DELETE FROM #deductions 
	WHERE Priority = MinPriority
	
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 2, -1, @@ERROR 	

	IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END
	
	/************************************************************************* 
	 Map 4th Priority Deductions
	**************************************************************************/ 	
	SET @varLogMsg = 'Map 4th Priority Deductions' 
	
	UPDATE d
	SET MinPriority = dd.mp
	FROM #deductions d
		INNER JOIN (SELECT EmployeeID, MIN(Priority) as mp FROM #deductions GROUP BY EmployeeID) dd
			ON dd.EmployeeID = d.EmployeeID

	UPDATE DOD
	SET DeductionType4 = d.Type,
		DeductionAmount4 = REPLACE(STR(REPLACE(d.Amount,'.',''),9), ' ', '0'),
		DeductionPeriod4 = 'WK '
	FROM #deductions d
		INNER JOIN DataOutTCSDeduction DOD
			ON DOD.EmployeeID = d.EmployeeID
			AND DOD.mapJobsID = @intJobsID
	WHERE d.Priority = d.MinPriority

	DELETE FROM #deductions 
	WHERE Priority = MinPriority
	
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 2, -1, @@ERROR 	

	IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

	/************************************************************************* 
	 Map 5th Priority Deductions
	**************************************************************************/ 	
	SET @varLogMsg = 'Map 5th Priority Deductions' 
	
	UPDATE d
	SET MinPriority = dd.mp
	FROM #deductions d
		INNER JOIN (SELECT EmployeeID, MIN(Priority) as mp FROM #deductions GROUP BY EmployeeID) dd
			ON dd.EmployeeID = d.EmployeeID

	UPDATE DOD
	SET DeductionType5 = d.Type,
		DeductionAmount5 = REPLACE(STR(REPLACE(d.Amount,'.',''),9), ' ', '0'),
		DeductionPeriod5 = 'WK '
	FROM #deductions d
		INNER JOIN DataOutTCSDeduction DOD
			ON DOD.EmployeeID = d.EmployeeID
			AND DOD.mapJobsID = @intJobsID
	WHERE d.Priority = d.MinPriority

	DELETE FROM #deductions 
	WHERE Priority = MinPriority
	
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 2, -1, @@ERROR 	

	IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

	/************************************************************************* 
	 Map 6th Priority Deductions
	**************************************************************************/ 	
	SET @varLogMsg = 'Map 6th Priority Deductions' 
	
	UPDATE d
	SET MinPriority = dd.mp
	FROM #deductions d
		INNER JOIN (SELECT EmployeeID, MIN(Priority) as mp FROM #deductions GROUP BY EmployeeID) dd
			ON dd.EmployeeID = d.EmployeeID

	UPDATE DOD
	SET DeductionType6 = d.Type,
		DeductionAmount6 = REPLACE(STR(REPLACE(d.Amount,'.',''),9), ' ', '0'),
		DeductionPeriod6 = 'WK '
	FROM #deductions d
		INNER JOIN DataOutTCSDeduction DOD
			ON DOD.EmployeeID = d.EmployeeID
			AND DOD.mapJobsID = @intJobsID
	WHERE d.Priority = d.MinPriority

	DELETE FROM #deductions 
	WHERE Priority = MinPriority
	
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 2, -1, @@ERROR 

	IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

	/************************************************************************* 
	 Map 7th Priority Deductions
	**************************************************************************/ 	
	SET @varLogMsg = 'Map 7th Priority Deductions' 
	
	UPDATE d
	SET MinPriority = dd.mp
	FROM #deductions d
		INNER JOIN (SELECT EmployeeID, MIN(Priority) as mp FROM #deductions GROUP BY EmployeeID) dd
			ON dd.EmployeeID = d.EmployeeID

	UPDATE DOD
	SET DeductionType7 = d.Type,
		DeductionAmount7 = REPLACE(STR(REPLACE(d.Amount,'.',''),9), ' ', '0'),
		DeductionPeriod7 = 'WK '
	FROM #deductions d
		INNER JOIN DataOutTCSDeduction DOD
			ON DOD.EmployeeID = d.EmployeeID
			AND DOD.mapJobsID = @intJobsID
	WHERE d.Priority = d.MinPriority

	DELETE FROM #deductions 
	WHERE Priority = MinPriority
	
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 2, -1, @@ERROR 

	IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END
	/************************************************************************* 
	 Map 8th Priority Deductions
	**************************************************************************/ 	
	SET @varLogMsg = 'Map 8th Priority Deductions' 
	
	UPDATE d
	SET MinPriority = dd.mp
	FROM #deductions d
		INNER JOIN (SELECT EmployeeID, MIN(Priority) as mp FROM #deductions GROUP BY EmployeeID) dd
			ON dd.EmployeeID = d.EmployeeID

	UPDATE DOD
	SET DeductionType8 = d.Type,
		DeductionAmount8 = REPLACE(STR(REPLACE(d.Amount,'.',''),9), ' ', '0'),
		DeductionPeriod8 = 'WK '
	FROM #deductions d
		INNER JOIN DataOutTCSDeduction DOD
			ON DOD.EmployeeID = d.EmployeeID
			AND DOD.mapJobsID = @intJobsID
	WHERE d.Priority = d.MinPriority

	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 2, -1, @@ERROR 

	IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

	DROP TABLE #deductions
	/************************************************************************* 
	 Delete Empty Deductions
	**************************************************************************/ 	
	SET @varLogMsg = 'Delete Empty Deductions' 
	
	DELETE FROM DataOutTCSDeduction
	WHERE DeductionType1 IS NULL
		AND DeductionAmount1 IS NULL
		AND DeductionPeriod1 IS NULL

	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 2, -1, @@ERROR 

	IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END
/***************************************************************************** 
 Delete Empty Records
******************************************************************************/ 
SET @varLogMsg = 'Delete Empty Records' 

DELETE FROM DataOutTCSDemo
WHERE (EmployeeID IS NULL)
	AND( mapJobsID = @intJobsID )
	
DELETE FROM DataOutTCSCoverage
WHERE (EmployeeID IS NULL) 	
	AND ( mapJobsID = @intJobsID )
	
DELETE FROM DataOutTCSDeduction
WHERE (EmployeeID IS NULL) 	
	AND ( mapJobsID = @intJobsID )
	
DELETE FROM DataOutTCSFMLA1
WHERE (EmployeeID IS NULL)
	AND ( mapJobsID = @intJobsID )
	
DELETE FROM DataOutTCSFMLA2
WHERE (EmployeeID IS NULL)
	AND ( mapJobsID = @intJobsID )

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

/***************************************************************************** 
 Update Trailer Record Counts
******************************************************************************/ 
SET @varLogMsg = 'Update Trailer Record Counts' 

EXEC sp_TCS_Update_TrailerCounts @intEmployersID, @intJobsID, @intLogLoadID 
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

/***************************************************************************** 
 Add Customer Number to Tables
******************************************************************************/ 
SET @varLogMsg = 'Add Customer Number to Tables'

UPDATE DO SET CustomerNumber = @customerNumber FROM DataOutTCSHeader	DO WHERE DO.mapJobsID = @intJobsID
UPDATE DO SET CustomerNumber = @customerNumber FROM DataOutTCSDemo 		DO WHERE DO.mapJobsID = @intJobsID
UPDATE DO SET CustomerNumber = @customerNumber FROM DataOutTCSCoverage 	DO WHERE DO.mapJobsID = @intJobsID
UPDATE DO SET CustomerNumber = @customerNumber FROM DataOutTCSDeduction DO WHERE DO.mapJobsID = @intJobsID
UPDATE DO SET CustomerNumber = @customerNumber FROM DataOutTCSFMLA1 	DO WHERE DO.mapJobsID = @intJobsID
UPDATE DO SET CustomerNumber = @customerNumber FROM DataOutTCSFMLA2 	DO WHERE DO.mapJobsID = @intJobsID
UPDATE DO SET CustomerNumber = @customerNumber FROM DataOutTCSTrailer	DO WHERE DO.mapJobsID = @intJobsID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 
 
RETURN 
 
 
ERRORHANDLER:
 --DROP Temp Table if it exists
 IF OBJECT_ID('tempdb..#deductions') IS NOT NULL
 BEGIN
	DROP TABLE #deductions
 END
 --Get the SP Name 
SELECT @varSPName = OBJECT_NAME(@@PROCID)


 
 -- Store the Error Message in the var 
 SELECT @varMessage = 
  CASE @intError 
   WHEN 10 THEN 'Error at ' + @varLogMsg 
   ELSE 'General Error at #' + Cast(@intError as varchar) 
  END 
 
 --This will Raise the Error with the SP Name :: Error Message Set Above 
 SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'') 
 
 /************************************************************************* 
  Log Error and Conclude Job Logging to mapDataProcessorMonitor 
 *************************************************************************/ 
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, 'Error', @varMessage, 0 ,0 
 
 
 RAISERROR(@varMessage, 16, 1) 
 
 RETURN 

go
dba.stagetodbo
go
