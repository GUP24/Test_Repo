CREATE PROCEDURE stage.sp_JobLogic_USANA_C01_834_Regence_Medical
	( 
		@intEmployersID  	as int, 
		@intJobsID    		as int, 
		@intLogLoadID  		as int, 
		@intTestMode  		as int, 
		@intAuditMode  		as int, 
		@intTrackChanges	as int 
	) 

AS

/******************************************************************
Purpose :	This Proc will run Job specific logic for the 834 data 
			feed from USANA to Regence Medical

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

History	:	Richard W Collins		11/16/2004	Created

			Richard W Collins		12/20/2004 	Update REF02 in Health Coverage Policy # if different coverage levels are 
												used from Medical to Dental
	
			Richard W Collins		12/21/2004	Per TD#2386 set all INS03 to HD01 by setting them equal to 021
	
			Richard W Collins		01/13/2005	Per TD#2386 Set Medical and Dental REF02 to Medical only, Dental only codes for
												enrollments with 2 HLT loops due to difference coverage levels between Medical and 
												Dental coverages.
	
			Richard W Collins		01/18/2005	Fixed error in logic for Health Policy Number REF02
			
			Richard W Collins		07/07/2005	Per TD #4350 
												* Added logic to count SE records for Dental terms when 2 HD loops are sent.
			
			Richard W Collins		07/08/2005	Per TD #4350
												* Change Loop 1000A, N103 from FI to ZZ
			
			Richard W Collins		08/03/2005	Per TD #4350
												* Fixed bug in logic from 7/7/2005 to look at IncludeInFile Flag
			
			Richard W Collins		11/21/2005	Per TD #535 (BAEDI)
												* Added mapping for Loop 2300 Health Policy # since Product 1, Option 4 were added for 2006
			
			Richard W Collins		08/03/2006	TD #922
												Converted to DP.NET
			
			Thuy Bui				12/15/2006	TD #1876
												Bernard, Tony <$kfab>, 12/14/2006: 
												please update interface to use new group numbers for the high deductible 
												medical plan. Changes in version 2007.02 in blue.  We will also be adding 
												some exclusion criteria for some option changes for 2007 but do not need 
												those at this time, only the group number changes. When complete pull a 
												test file agaisnt NY tables and have Eric Vaughn review results. Thanks!
												
												Removed REF02 mapping. Interface now used map834Conversion data.
												
			Gopala					12/26/2006	Reversed changes made on 12/15/2006. Created new job for NY mode.
												Modified REF02 mapping per TD #1876
Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 64
SET		@intJobsID 			= 586
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_USANA_C01_834_Regence_Medical]	@intEmployersID, 
															@intJobsID,
															@intLogLoadID,
															@intTestMode,
															@intAuditMode,
															@intTrackChanges
*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)

DECLARE	@numIsaRecordID			numeric
DECLARE	@numGsRecordID			numeric
DECLARE	@numStRecordID			numeric
DECLARE	@num1000C				numeric

DECLARE	@varIsaID				varchar(15)
DECLARE	@varGsID				varchar(15)
DECLARE	@varStID				varchar(15)

DECLARE	@varBGN08				varchar(2)

DECLARE @varStoredProc			varchar(200)
DECLARE @varLogMsg				varchar(200)

/*
	DECLARE	@intEmployersID		int
	DECLARE	@intJobsID			int
	DECLARE	@intLogLoadID		int
	DECLARE	@intTestMode		int
	DECLARE	@intAuditMode		int
	DECLARE	@intTrackChanges	int

	SET 	@intEmployersID		= 64
	SET		@intJobsID 			= 586
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_USANA_C01_834_Regence_Medical'

SET @varLogMsg = 'sp_834_GetInterchangeCtrlNumber'	

EXEC sp_834_GetInterchangeCtrlNumber 	@intEmployersID, 
										@intJobsID, 
										@varIsaID OUTPUT 
					
					
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END
	
SET	@varGsID = '1'
SET	@varStID = '0001'

IF	@intAuditMode IS NULL
	BEGIN
		SET @intError = 2
		GOTO ERRORHANDLER
	END

SET	@varBGN08 = ''
IF	@intAuditMode = 1
	SET	@varBGN08 = '4'
ELSE
	IF @intAuditMode = 0
		SET @varBGN08 = '2'
		

/*******************************
		ISA
*******************************/
SET @varLogMsg = '834 Header Mapping'		

EXEC @numIsaRecordID = sp_834_InsertISA	@intEmployersID, @intJobsID, @intLogLoadID, @intTestMode, 
										@varISA01 = '00', 
										@varISA02 = '          ', 
										@varISA03 = '00', 
										@varISA04 = '          ', 
										@varISA05 = 'ZZ', 
										@varISA06 = 'HT008004-001', 
										@varISA07 = 'ZZ', 
										@varISA08 = 'HT000001-002', 
										@varISA11 = 'U', 
										@varISA12 = '00401', 
										@varISA13 = @varIsaID, 
										@varISA14 = '0', 
										@varISA16 = '>'


/************************
	GS
************************/
EXEC @numGsRecordID = sp_834_InsertGS	@intEmployersID, @intJobsID, @intLogLoadID, @intTestMode, 
										@varGS01 = 'BE', 
										@varGS02 = '010278678', 
										@varGS03 = '870200138', 
										@varGS06 = @varGsID, 
										@varGS07 = 'X', 
										@varGS08 = '004010X095A1', 
										@numIsaRecordID = @numIsaRecordID, 
										@numParentRecordID = @numIsaRecordID


/***********************
	ST
***********************/
EXEC @numStRecordID = sp_834_InsertST	@intEmployersID, @intJobsID, @intLogLoadID, @intTestMode, 
										@varST02 = @varStID, 
										@numIsaRecordID = @numIsaRecordID, 
										@numGsRecordID = @numGsRecordID, 
										@numParentRecordID = @numGsRecordID

/*********************
	BGN
*********************/
EXEC sp_834_InsertBGN					@intEmployersID, @intJobsID, @intLogLoadID, @intTestMode, 
										@varBGN01 = '00', 
										@varBGN08 = @varBGN08, 
										@intSendTimeCode = 1, 
										@numIsaRecordID = @numIsaRecordID, 
										@numGsRecordID = @numGsRecordID, 
										@numStRecordID = @numStRecordID, 
										@numParentRecordID = @numStRecordID
	

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END


EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg		


/*********************
	REF
*********************/
/*
SET @varLogMsg = '834 Transaction Set Policy'	

EXEC sp_834_InsertREF_TransactionSetPolicyNumber	@intEmployersID, @intJobsID, 
							@intLogLoadID, @intTestMode, 
							@varREF02 = '000000000000PM056110001', 
							@numIsaRecordID = @numIsaRecordID, 
							@numGsRecordID = @numGsRecordID, 
							@numStRecordID = @numStRecordID, 
							@numParentRecordID = @numStRecordID						

							
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END
	
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg								
*/													


/******************
	DTP - File Effective Date
******************/
/*
SET @varLogMsg = '834 File Effective Date'

DECLARE @varCurrentDate DateTime
SET @varCurrentDate = CONVERT(varchar, GETDATE(), 112)
EXEC sp_834_InsertDTP_FileEffectiveDate		@intEmployersID, @intJobsID, @intLogLoadID, @intTestMode,
						@varDTP01		= '007',
						-- @varDTP03		= '20000101',
						@varDTP03		= @varCurrentDate,
						@numIsaRecordID 	= @numIsaRecordID, 
						@numGsRecordID 		= @numGsRecordID, 
						@numStRecordID 		= @numStRecordID, 
						@numParentRecordID 	= @numStRecordID
						


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 	@varLogMsg							
*/	


/*******************
	1000 A - Sponsor Name
*******************/
SET @varLogMsg = '834 Loop 1000 Mapping'

EXEC sp_834_InsertN1_1000A_SponsorName	@intEmployersID, @intJobsID, @intLogLoadID, @intTestMode, 
										'P5', 			--@varN101, 
										'USANA', 		--@varN102, 
										'ZZ', 			--@varN103, 
										'870500306', 		--@varN104, 
										@numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID

										
/*******************
	1000 B - Payer Name
*******************/
EXEC sp_834_InsertN1_1000B_PayerName	@intEmployersID, @intJobsID, @intLogLoadID, @intTestMode, 
										'IN', 			--@varN101, 
										'REGENCE BLUE CROSS BLUESHIELD OF UTAH',	--@varN102, 
										'FI',			--@varN103, 
										'870200138',		--@varN104, 
										@numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID


/*******************
	1000 C - TPA / Broker Name
*******************/
EXEC @num1000C = sp_834_InsertN1_1000C_TPABrokerName	@intEmployersID, @intJobsID, @intLogLoadID, @intTestMode, 
														'TV',			--@varN101, 
														'UnumProvident Campus',	--@varN102, 
														'FI',			--@varN103, 
														'010278678',		--@varN104, 
														@numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg 						

							
/************************************************
	***************************************
		Insert the Dynamic Mapping Group 1
	***************************************
************************************************/
SET @varLogMsg = 'Dynamic Mapping'

EXEC sp_br_DynamicMapping	@intEmployersID, 
							@intJobsID, 
							@intLogLoadID, 
							1


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/*************************************************************************
		834 Conversions
*************************************************************************/
SET @varLogMsg = '834 Conversions for Job'

EXEC sp_834_Conversion		@intJobsID


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg



/*************************************************************************
	834 Field Conversions
*************************************************************************/

SET @varLogMsg = '834 Field Conversions'

EXEC sp_834_FieldConversion	@intEmployersID, @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/*************************************************************************
	Pre track changes Job Logic  (normally all custom logic done HERE)
*************************************************************************/
/*	
	Update Loop 2300, Health Coverage Policy Number, REF02
*/
--BAFF ProductCode 1 ONLY
--HealthWise Medical WithOut Dental, Employees
UPDATE		DataOut834REF
SET		REF02_Reference_Ident = '45300'
FROM		DataOut834REF
WHERE		mapJobsID = @intJobsID
AND		IsSubscriber = 1
AND		mapSegmentID = 50
AND		mapLoopID = 17
AND		MapperID In   -- HealthWise Medical
		(
			Select 	MapperID
			FROM	DataOutSingleBAFFEmployeeCoverage
			WHERE	ProductsID = '1'
			AND	OptionsID = '1'
			AND	mapJobsID = @intJobsID
		)
AND		MapperID Not In -- Dental
		(
			Select 	MapperID
			FROM	DataOutSingleBAFFEmployeeCoverage
			WHERE	ProductsID = '2'
			AND	OptionsID = '2'
			AND	mapJobsID = @intJobsID
		)

--BAFF ProductCode 1 ONLY

--HealthWise Medical WithOut Dental, Dependents
UPDATE		DataOut834REF
SET		REF02_Reference_Ident = '45300'
FROM		DataOut834REF
WHERE		mapJobsID = @intJobsID
AND		IsSubscriber = 0
AND		mapSegmentID = 50
AND		mapLoopID = 17
AND		MapperID In   -- HealthWise Medical
		(
			Select 	MapperID
			FROM	DataOutSingleBAFFDependentCoverage
			WHERE	ProductsID = '1'
			AND	OptionsID = '1'
			AND	mapJobsID = @intJobsID
		)
AND		MapperID Not In -- Dental
		(
			Select 	MapperID
			FROM	DataOutSingleBAFFDependentCoverage
			WHERE	ProductsID = '2'
			AND	OptionsID = '2'
			AND	mapJobsID = @intJobsID
		)

--BAFF ProductCode 1 ONLY
--BlueCross Medical WithOut Dental, Employees
UPDATE		DataOut834REF
SET		REF02_Reference_Ident = '99084'
FROM		DataOut834REF
WHERE		mapJobsID = @intJobsID
AND		IsSubscriber = 1
AND		mapSegmentID = 50
AND		mapLoopID = 17
AND		MapperID In   -- BlueCross Medical
		(
			Select 	MapperID
			FROM	DataOutSingleBAFFEmployeeCoverage
			WHERE	ProductsID = '1'
			AND	OptionsID = '3'
			AND	mapJobsID = @intJobsID
		)
AND		MapperID Not In -- Dental
		(
			Select 	MapperID
			FROM	DataOutSingleBAFFEmployeeCoverage
			WHERE	ProductsID = '2'
			AND	OptionsID = '2'
			AND	mapJobsID = @intJobsID
		)

--BAFF ProductCode 1 ONLY
--BlueCross Medical WithOut Dental, Dependents
UPDATE	DataOut834REF
SET		REF02_Reference_Ident = '99084'
FROM	DataOut834REF
WHERE	mapJobsID = @intJobsID
AND		IsSubscriber = 0
AND		mapSegmentID = 50
AND		mapLoopID = 17
AND		MapperID In   -- BlueCross Medical
		(
			Select 	MapperID
			FROM	DataOutSingleBAFFDependentCoverage
			WHERE	ProductsID = '1'
			AND	OptionsID = '3'
			AND	mapJobsID = @intJobsID
		)
AND		MapperID Not In -- Dental
		(
			Select 	MapperID
			FROM	DataOutSingleBAFFDependentCoverage
			WHERE	ProductsID = '2'
			AND	OptionsID = '2'
			AND	mapJobsID = @intJobsID
		)

--BAFF ProductCode 1 ONLY
--ValueCare Medical WithOut Dental, Employees
UPDATE		DataOut834REF
SET		REF02_Reference_Ident = '27948'
FROM		DataOut834REF
WHERE		mapJobsID = @intJobsID
AND		IsSubscriber = 1
AND		mapSegmentID = 50
AND		mapLoopID = 17
AND		MapperID In   -- ValueCare Medical
		(
			Select 	MapperID
			FROM	DataOutSingleBAFFEmployeeCoverage
			WHERE	ProductsID = '1'
			AND	OptionsID = '2'
			AND	mapJobsID = @intJobsID
		)
AND		MapperID Not In -- Dental
		(
			Select 	MapperID
			FROM	DataOutSingleBAFFEmployeeCoverage
			WHERE	ProductsID = '2'
			AND	OptionsID = '2'
			AND	mapJobsID = @intJobsID
		)

--BAFF ProductCode 1 ONLY
--ValueCare Medical WithOut Dental, Dependents
UPDATE		DataOut834REF
SET		REF02_Reference_Ident = '27948'
FROM		DataOut834REF
WHERE		mapJobsID = @intJobsID
AND		IsSubscriber = 0
AND		mapSegmentID = 50
AND		mapLoopID = 17
AND		MapperID In   -- ValueCare Medical
		(
			Select 	MapperID
			FROM	DataOutSingleBAFFDependentCoverage
			WHERE	ProductsID = '1'
			AND	OptionsID = '2'
			AND	mapJobsID = @intJobsID
		)
AND		MapperID Not In -- Dental
		(
			Select 	MapperID
			FROM	DataOutSingleBAFFDependentCoverage
			WHERE	ProductsID = '2'
			AND	OptionsID = '2'
			AND	mapJobsID = @intJobsID
		)



--BAFF ProductCode 1 and 2 - Same Coverage Level
--ValueCare Medical With Dental, Employees
UPDATE		DataOut834REF
SET		REF02_Reference_Ident = '26777'
FROM		DataOut834REF
WHERE		mapJobsID = @intJobsID
AND		IsSubscriber = 1
AND		mapSegmentID = 50
AND		mapLoopID = 17
AND		MapperID In   -- ValueCare Medical
		(
			Select 	MapperID
			FROM	DataOutSingleBAFFEmployeeCoverage
			WHERE	ProductsID = '1'
			AND	OptionsID = '2'
			AND	mapJobsID = @intJobsID
		)
AND		MapperID In -- Dental
		(
			Select 	MapperID
			FROM	DataOutSingleBAFFEmployeeCoverage
			WHERE	ProductsID = '2'
			AND	OptionsID = '2'
			AND	mapJobsID = @intJobsID
		)

--BAFF ProductCode 1 and 2 - Same Coverage Level
--ValueCare Medical With Dental, Dependents
UPDATE		DataOut834REF
SET		REF02_Reference_Ident = '26777'
FROM		DataOut834REF
WHERE		mapJobsID = @intJobsID
AND		IsSubscriber = 0
AND		mapSegmentID = 50
AND		mapLoopID = 17
AND		MapperID In   -- ValueCare Medical
		(
			Select 	MapperID
			FROM	DataOutSingleBAFFDependentCoverage
			WHERE	ProductsID = '1'
			AND	OptionsID = '2'
			AND	mapJobsID = @intJobsID
		)
AND		MapperID In -- Dental
		(
			Select 	MapperID
			FROM	DataOutSingleBAFFDependentCoverage
			WHERE	ProductsID = '2'
			AND	OptionsID = '2'
			AND	mapJobsID = @intJobsID
		)

--BAFF ProductCode 1 and 2 - Same Coverage Level
--HealthWise Medical With Dental, Employees
UPDATE		DataOut834REF
SET		REF02_Reference_Ident = '45299'
FROM		DataOut834REF
WHERE		mapJobsID = @intJobsID
AND		IsSubscriber = 1
AND		mapSegmentID = 50
AND		mapLoopID = 17
AND		MapperID In   -- HealthWise Medical
		(
			Select 	MapperID
			FROM	DataOutSingleBAFFEmployeeCoverage
			WHERE	ProductsID = '1'
			AND	OptionsID = '1'
			AND	mapJobsID = @intJobsID
		)
AND		MapperID In -- Dental
		(
			Select 	MapperID
			FROM	DataOutSingleBAFFEmployeeCoverage
			WHERE	ProductsID = '2'
			AND	OptionsID = '2'
			AND	mapJobsID = @intJobsID
		)

--BAFF ProductCode 1 and 2 - Same Coverage Level
--HealthWise Medical With Dental, Dependents
UPDATE		DataOut834REF
SET		REF02_Reference_Ident = '45299'
FROM		DataOut834REF
WHERE		mapJobsID = @intJobsID
AND		IsSubscriber = 0
AND		mapSegmentID = 50
AND		mapLoopID = 17
AND		MapperID In   -- HealthWise Medical
		(
			Select 	MapperID
			FROM	DataOutSingleBAFFDependentCoverage
			WHERE	ProductsID = '1'
			AND	OptionsID = '1'
			AND	mapJobsID = @intJobsID
		)
AND		MapperID In -- Dental
		(
			Select 	MapperID
			FROM	DataOutSingleBAFFDependentCoverage
			WHERE	ProductsID = '2'
			AND	OptionsID = '2'
			AND	mapJobsID = @intJobsID
		)

--BAFF ProductCode 1 and 2 - Same Coverage Level
--BlueCross Medical With Dental, Employees
UPDATE		DataOut834REF
SET		REF02_Reference_Ident = '99083'
FROM		DataOut834REF
WHERE		mapJobsID = @intJobsID
AND		IsSubscriber = 1
AND		mapSegmentID = 50
AND		mapLoopID = 17
AND		MapperID In   -- BlueCross Medical
		(
			Select 	MapperID
			FROM	DataOutSingleBAFFEmployeeCoverage
			WHERE	ProductsID = '1'
			AND	OptionsID = '3'
			AND	mapJobsID = @intJobsID
		)
AND		MapperID In -- Dental
		(
			Select 	MapperID
			FROM	DataOutSingleBAFFEmployeeCoverage
			WHERE	ProductsID = '2'
			AND	OptionsID = '2'
			AND	mapJobsID = @intJobsID
		)

--BAFF ProductCode 1 and 2 - Same Coverage Level
--BlueCross Medical With Dental, Dependents
UPDATE		DataOut834REF
SET		REF02_Reference_Ident = '99083'
FROM		DataOut834REF
WHERE		mapJobsID = @intJobsID
AND		IsSubscriber = 0
AND		mapSegmentID = 50
AND		mapLoopID = 17
AND		MapperID In   -- BlueCross Medical
		(
			Select 	MapperID
			FROM	DataOutSingleBAFFDependentCoverage
			WHERE	ProductsID = '1'
			AND	OptionsID = '3'
			AND	mapJobsID = @intJobsID
		)
AND		MapperID In -- Dental
		(
			Select 	MapperID
			FROM	DataOutSingleBAFFDependentCoverage
			WHERE	ProductsID = '2'
			AND	OptionsID = '2'
			AND	mapJobsID = @intJobsID
		)


--BAFF Product Code = 2 ONLY 
--Dental Only, Employees
UPDATE		DataOut834REF
SET		REF02_Reference_Ident = '13149'
FROM		DataOut834REF
WHERE		mapJobsID = @intJobsID
AND		IsSubscriber = 1
AND		mapSegmentID = 50
AND		mapLoopID = 17
AND		MapperID In   -- Dental Coverage
		(
			Select 	MapperID
			FROM	DataOutSingleBAFFEmployeeCoverage
			WHERE	ProductsID = '2'
			AND	OptionsID = '2'
			AND	mapJobsID = @intJobsID
		)
AND		MapperID Not In -- No Medical
		(
			Select 	MapperID
			FROM	DataOutSingleBAFFEmployeeCoverage
			WHERE	ProductsID = '1'
			AND	OptionsID <> '99'
			AND	mapJobsID = @intJobsID
		)

--BAFF Product Code = 2 ONLY 
--Dental Only, Dependents
UPDATE		DataOut834REF
SET		REF02_Reference_Ident = '13149'
FROM		DataOut834REF
WHERE		mapJobsID = @intJobsID
AND		IsSubscriber = 0
AND		mapSegmentID = 50
AND		mapLoopID = 17
AND		MapperID In   -- Dental Coverage
		(
			Select 	MapperID
			FROM	DataOutSingleBAFFDependentCoverage
			WHERE	ProductsID = '2'
			AND	OptionsID = '2'
			AND	mapJobsID = @intJobsID
		)
AND		MapperID Not In -- No Medical
		(
			Select 	MapperID
			FROM	DataOutSingleBAFFDependentCoverage
			WHERE	ProductsID = '1'
			AND	OptionsID <> '99'
			AND	mapJobsID = @intJobsID
		)



/*
	Richard W Collins	11/21/05 
	TD #535 (BAEDI)
	Added mapping for Loop 2300 Health Policy # since Product 1, Option 4 were added for 2006
*/

	
--  BAFF ProductCode 1, Option 4 Coverage Level = 1
--  Subscribers / Dependents

UPDATE	DataOut834REF
SET		REF02_Reference_Ident = '42558' --'99140'  (TD #1876)
FROM	DataOut834REF
WHERE	mapJobsID = @intJobsID
AND		mapSegmentID = 50
AND		mapLoopID = 17
AND		mapDMTableID in (79, 80)
AND		ProductBAFFCode = '1'
AND		OptionBAFFCode = '4'
AND		CoverageLevelBAFFCode = '1'


--  BAFF ProductCode 1, Option 4 Coverage Level = 3, 35 or 46
--  Subscribers / Dependents

UPDATE	DataOut834REF
SET		REF02_Reference_Ident = '42559' --'99141'  (TD #1876)
FROM	DataOut834REF
WHERE	mapJobsID = @intJobsID
AND		mapSegmentID = 50
AND		mapLoopID = 17
AND		mapDMTableID in (79, 80)
AND		ProductBAFFCode = '1'
AND		OptionBAFFCode = '4'
AND		CoverageLevelBAFFCode in ('3','35','46')

--	DENTAL
--  BAFF ProductCode 2, Option 1
--  Subscribers / Dependents having Medical Product 1, Option 4
--
UPDATE	DENT
SET		DENT.[REF02_Reference_Ident] = '13149'
FROM	DataOut834REF DENT
		INNER JOIN	DataOut834REF MED		ON	DENT.[mapJobsID]			=	MED.[mapJobsID]
											AND	DENT.[MapperID]				=	MED.[MapperID]
											AND	MED.[REF02_Reference_Ident]	in	('99140','99141')
WHERE	DENT.[mapJobsID] 		= 	@intJobsID
AND		DENT.[mapSegmentID] 	= 	50
AND		DENT.[mapLoopID] 		= 	17
AND		DENT.[REF02_Reference_Ident] = '2'
AND		DENT.[mapDMTableID] 	in (79,	80,	384, 389)



/*
	END TD #535 (BAEDI) Modifications.
*/

		

/*
	Richard W Collins	12/20/04 - Updated 1/19/05
	Update REF02 in Health Coverage Policy # if different coverage levels are 
	used from Medical to Dental
*/



-- Update Medical and Dental with different coverage levels, Employees and Dependents
-- RWC per TD #2386 set Medical to 45300 and Dental to 13149 when 2 loops HLT loops due to
-- Different coverage levels between Medical and Dental


-- BAFF ProductCode 1 and 2 (Medical / Dental) - Difference Coverage Level
-- Product 1, Option 1
-- Healthwise Medical w/o Dental (Name of Product/Option)
UPDATE		DataOut834REF
SET		REF02_Reference_Ident = '45300'
FROM		DataOut834REF DOREF
WHERE		mapJobsID = @intJobsID
--AND		IsSubscriber = 1
AND		mapSegmentID = 50
AND		mapLoopID = 17
AND		mapDMTableID in (79,80)  -- 1st 2300 REF loop
AND		DOREF.SubscriberMapperID In   -- BlueCross Medical
		(
			Select 		BAFFEC1.MapperID
			FROM		DataOutSingleBAFFEmployeeCoverage BAFFEC1
			INNER JOIN	DataOutSingleBAFFEmployeeCoverage BAFFEC2
					ON	BAFFEC1.MapperID = BAFFEC2.MapperID
					AND	BAFFEC1.MapJobsID = BAFFEC2.mapJobsID 
			WHERE		BAFFEC1.ProductsID ='1'
			AND		BAFFEC1.OptionsID IN ('1')
			AND		BAFFEC2.ProductsID = '2'
			AND		BAFFEC2.OptionsID IN ('2')
			AND		BAFFEC1.CoverageLevelsID <> BAFFEC2.CoverageLevelsID
			AND		BAFFEC1.mapJobsID = @intJobsID
		)	


-- BAFF ProductCode 1 and 2 (Medical / Dental) - Difference Coverage Level
-- Product 1, Option 3
-- BlueCross Medical w/o Dental (Name of product/option)

UPDATE		DataOut834REF
SET		REF02_Reference_Ident = '99084'
FROM		DataOut834REF DOREF
WHERE		mapJobsID = @intJobsID
--AND		IsSubscriber = 1
AND		mapSegmentID = 50
AND		mapLoopID = 17
AND		mapDMTableID in (79,80)  -- 1st 2300 REF loop
AND		DOREF.SubscriberMapperID In   -- BlueCross Medical
		(
			Select 		BAFFEC1.MapperID
			FROM		DataOutSingleBAFFEmployeeCoverage BAFFEC1
			INNER JOIN	DataOutSingleBAFFEmployeeCoverage BAFFEC2
					ON	BAFFEC1.MapperID = BAFFEC2.MapperID
					AND	BAFFEC1.MapJobsID = BAFFEC2.mapJobsID 
			WHERE		BAFFEC1.ProductsID ='1'
			AND		BAFFEC1.OptionsID IN ('3')
			AND		BAFFEC2.ProductsID = '2'
			AND		BAFFEC2.OptionsID IN ('2')
			AND		BAFFEC1.CoverageLevelsID <> BAFFEC2.CoverageLevelsID
			AND		BAFFEC1.mapJobsID = @intJobsID
		)	


-- BAFF ProductCode 1 and 2 (Medical / Dental) - Difference Coverage Level
-- Product 1, Option 2
-- ValueCare Medical w/o Dental (Name of product/option)

UPDATE	DataOut834REF
SET		REF02_Reference_Ident = '27948'
FROM	DataOut834REF DOREF
WHERE	mapJobsID = @intJobsID
--AND	IsSubscriber = 1
AND		mapSegmentID = 50
AND		mapLoopID = 17
AND		mapDMTableID in (79,80)  -- 1st 2300 REF loop
AND		DOREF.SubscriberMapperID In   -- BlueCross Medical
		(
			Select 		BAFFEC1.MapperID
			FROM		DataOutSingleBAFFEmployeeCoverage BAFFEC1
			INNER JOIN	DataOutSingleBAFFEmployeeCoverage BAFFEC2
					ON	BAFFEC1.MapperID = BAFFEC2.MapperID
					AND	BAFFEC1.MapJobsID = BAFFEC2.mapJobsID 
			WHERE		BAFFEC1.ProductsID ='1'
			AND		BAFFEC1.OptionsID IN ('2')
			AND		BAFFEC2.ProductsID = '2'
			AND		BAFFEC2.OptionsID IN ('2')
			AND		BAFFEC1.CoverageLevelsID <> BAFFEC2.CoverageLevelsID
			AND		BAFFEC1.mapJobsID = @intJobsID
		)	

-- BAFF ProductCode 1 and 2
-- Option 1-3 - Difference Coverage Level, Dental HD Loop
-- Dental Only
UPDATE		DataOut834REF
SET		REF02_Reference_Ident = '13149'
FROM		DataOut834REF DOREF
WHERE		mapJobsID = @intJobsID
--AND		IsSubscriber = 1
AND		mapSegmentID = 50
AND		mapLoopID = 17
AND		mapDMTableID in (384,389)  -- 2nd 2300 REF loop
AND		DOREF.SubscriberMapperID In   -- BlueCross Medical
		(
			Select 		BAFFEC1.MapperID
			FROM		DataOutSingleBAFFEmployeeCoverage BAFFEC1
			INNER JOIN	DataOutSingleBAFFEmployeeCoverage BAFFEC2
					ON	BAFFEC1.MapperID = BAFFEC2.MapperID
					AND	BAFFEC1.MapJobsID = BAFFEC2.mapJobsID 
			WHERE		BAFFEC1.ProductsID ='1'
			AND		BAFFEC1.OptionsID IN ('1','2','3')
			AND		BAFFEC2.ProductsID = '2'
			AND		BAFFEC2.OptionsID IN ('2')
			AND		BAFFEC1.CoverageLevelsID <> BAFFEC2.CoverageLevelsID
			AND		BAFFEC1.mapJobsID = @intJobsID
		)	



/*
	End 12/20/04 Changes, Modified 1/19/05
*/



-- Error Out HD01 loops for Dental if Med / Dental coverages are present with the same coverageLevel
-- HD loop
UPDATE		DataOut834HD
SET		IncludeInFile = 58
FROM		DataOut834HD
WHERE		MapperID In
(
	Select Distinct HD1.MapperID
	FROM		DataOut834HD HD1
	INNER JOIN	DataOut834HD HD2 
		ON	HD1.MapperID = HD2.MapperID
		AND	HD1.mapJobsID = HD2.mapJobsID
		AND	IsNull(HD1.HD05_Coverage_Level_Code,'') = IsNull(HD2.HD05_Coverage_Level_Code,'')
		AND	HD2.mapDMTableID In (324,329) and HD1.mapDMTableID In (73,74)
	WHERE	HD1.mapJobsID = @intJobsID

)
and MapJobsID = @intJobsID
and mapDMTableID in (324,329)

-- DTP 348/349 loop(s)
UPDATE		DataOut834DTP
SET		IncludeInFile = 58
FROM		DataOut834DTP
WHERE		MapperID In
(
	Select Distinct HD1.MapperID
	FROM		DataOut834HD HD1
	INNER JOIN	DataOut834HD HD2 
		ON	HD1.MapperID = HD2.MapperID
		AND	HD1.mapJobsID = HD2.mapJobsID
		AND	IsNull(HD1.HD05_Coverage_Level_Code,'') = IsNull(HD2.HD05_Coverage_Level_Code,'')
		AND	HD2.mapDMTableID In (324,329) and HD1.mapDMTableID In (73,74)
	WHERE	HD1.mapJobsID = @intJobsID

)
and MapJobsID = @intJobsID
and mapDMTableID in (344,349,354,359)

-- REF loop (Health Policy #)
UPDATE		DataOut834REF
SET		IncludeInFile = 58
FROM		DataOut834REF
WHERE		MapperID In
(
	Select Distinct HD1.MapperID
	FROM		DataOut834HD HD1
	INNER JOIN	DataOut834HD HD2 
		ON	HD1.MapperID = HD2.MapperID
		AND	HD1.mapJobsID = HD2.mapJobsID
		AND	IsNull(HD1.HD05_Coverage_Level_Code,'') = IsNull(HD2.HD05_Coverage_Level_Code,'')
		AND	HD2.mapDMTableID In (324,329) and HD1.mapDMTableID In (73,74)
	WHERE	HD1.mapJobsID = @intJobsID

)
and MapJobsID = @intJobsID
and mapDMTableID in (384,389)

/*

Show all Dependent HD04 Dental Loops for the cases where:

 	1. 	The subscriber has med / dental with different coverage levels
	2. 	The dependent has both med / dental coverage

These values were removed by setting the IncludeInFile flag to 58 but now will be reset to 1 

*/

-- 2nd HD Loops
UPDATE	DataOut834HD
SET	IncludeInFile = 1
FROM	DataOut834HD
WHERE	SubscriberMapperID In
(
	-- Subscriber Mapper ID having med / dental with different coverage levels for all medical options 1,2,3
	SELECT	SubscriberMapperID
	FROM	DataOut834HD
	WHERE	SubscriberMapperID 
	In
		(
		-- All Subscribers who have med / dental with different coverage levels for all medical options 1,2,3
			Select 		BAFFEC1.MapperID
			FROM		DataOutSingleBAFFEmployeeCoverage BAFFEC1
			INNER JOIN	DataOutSingleBAFFEmployeeCoverage BAFFEC2
					ON	BAFFEC1.MapperID = BAFFEC2.MapperID
					AND	BAFFEC1.MapJobsID = BAFFEC2.mapJobsID 
			WHERE		BAFFEC1.ProductsID ='1'
			AND		BAFFEC1.OptionsID IN ('1','2','3')
			AND		BAFFEC2.ProductsID = '2'
			AND		BAFFEC2.OptionsID IN ('2')
			AND		BAFFEC1.CoverageLevelsID <> BAFFEC2.CoverageLevelsID
			AND		BAFFEC1.mapJobsID = @intJobsID
		)
	And	IsSubScriber = 1
	and 	mapJobsID = @intJobsID
)
AND	mapJobsID = @intJobsID
AND	IsSubscriber = 0
AND	IncludeInFile = 58
and 	mapDMTableID in (324,329)


-- DTP 348/349 Loops
UPDATE	DataOut834DTP
SET	IncludeInFile = 1
FROM	DataOut834DTP
WHERE	SubscriberMapperID In
(
	-- Subscriber Mapper ID having med / dental with different coverage levels for all medical options 1,2,3
	SELECT	SubscriberMapperID
	FROM	DataOut834HD
	WHERE	SubscriberMapperID 
	In
		(
		-- All Subscribers who have med / dental with different coverage levels for all medical options 1,2,3
			Select 		BAFFEC1.MapperID
			FROM		DataOutSingleBAFFEmployeeCoverage BAFFEC1
			INNER JOIN	DataOutSingleBAFFEmployeeCoverage BAFFEC2
					ON	BAFFEC1.MapperID = BAFFEC2.MapperID
					AND	BAFFEC1.MapJobsID = BAFFEC2.mapJobsID 
			WHERE		BAFFEC1.ProductsID ='1'
			AND		BAFFEC1.OptionsID IN ('1','2','3')
			AND		BAFFEC2.ProductsID = '2'
			AND		BAFFEC2.OptionsID IN ('2')
			AND		BAFFEC1.CoverageLevelsID <> BAFFEC2.CoverageLevelsID
			AND		BAFFEC1.mapJobsID = @intJobsID
		)
	And	IsSubScriber = 1
	and 	mapJobsID = @intJobsID
)
AND	mapJobsID = @intJobsID
AND	IsSubscriber = 0
AND	IncludeInFile = 58
and 	mapDMTableID in (344,349,354,359)


-- REF Loops Health Coverage Policy #
UPDATE	DataOut834REF
SET		IncludeInFile = 1
FROM	DataOut834REF
WHERE	SubscriberMapperID In
(
	-- Subscriber Mapper ID having med / dental with different coverage levels for all medical options 1,2,3
	SELECT	SubscriberMapperID
	FROM	DataOut834HD
	WHERE	SubscriberMapperID 
	In
		(
		-- All Subscribers who have med / dental with different coverage levels for all medical options 1,2,3
			Select 		BAFFEC1.MapperID
			FROM		DataOutSingleBAFFEmployeeCoverage BAFFEC1
			INNER JOIN	DataOutSingleBAFFEmployeeCoverage BAFFEC2
					ON	BAFFEC1.MapperID = BAFFEC2.MapperID
					AND	BAFFEC1.MapJobsID = BAFFEC2.mapJobsID 
			WHERE		BAFFEC1.ProductsID ='1'
			AND		BAFFEC1.OptionsID IN ('1','2','3')
			AND		BAFFEC2.ProductsID = '2'
			AND		BAFFEC2.OptionsID IN ('2')
			AND		BAFFEC1.CoverageLevelsID <> BAFFEC2.CoverageLevelsID
			AND		BAFFEC1.mapJobsID = @intJobsID
		)
	And	IsSubScriber = 1
	and 	mapJobsID = @intJobsID
)
AND	mapJobsID = @intJobsID
AND	IsSubscriber = 0
AND	IncludeInFile = 58
and 	mapDMTableID in (384,389)


SET @varLogMsg = '834 Pre Track Changes Job Logic'

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/*************************************************************************
	834 Track Changes
*************************************************************************/
SET @varLogMsg = '834 Track Changes'	

EXEC sp_TrackChanges_834_Standard	@intEmployersID, @intJobsID, @intTestMode, @intLogLoadID, @intAuditMode


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg					


/*************************************************************************
	Post track changes Job Logic 
	(NOT STANDARD 834 Protocol!!!  DO NOT ADD CODE HERE UNLESS WE ARE DOING SPECIAL TC WORK)
*************************************************************************/
/*
SET @varLogMsg = '834 Pre Track Changes Job Logic'


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg
*/


/************************
	SE
************************/
SET @varLogMsg = '834 Trailer Records'

EXEC sp_834_InsertSE	@intEmployersID, @intJobsID, @intLogLoadID, @intTestMode, 
			@varSE02 	= @varStID, 
			@numIsaRecordID = @numIsaRecordID, 
			@numGsRecordID 	= @numGsRecordID, 
			@numStRecordID 	= @numStRecordID, 
			@numParentRecordID = @numStRecordID--@numGsRecordID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END
	
/************************
	GE
************************/
EXEC sp_834_InsertGE	@intEmployersID, @intJobsID, @intLogLoadID, @intTestMode, 
			@varGE02 	= @varGsID, 
			@numIsaRecordID = @numIsaRecordID, 
			@numGsRecordID 	= @numGsRecordID, 
			@numParentRecordID = @numGsRecordID--@numIsaRecordID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

	
/************************
	IEA
************************/
EXEC sp_834_InsertIEA	@intEmployersID, @intJobsID, @intLogLoadID, @intTestMode,
			@varIEA02 = @varIsaID,
			@numIsaRecordID = @numIsaRecordID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END


EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg	


/************************
Update the RecordID's (ParentRecordID)
************************/
SET @varLogMsg = '834 Update Linked RecordIDs'

EXEC sp_834_Update_Linked_RecordID	@intEmployersID, 
									@intJobsID, 
									8 --8 is the INS Loop

					
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg		


/************************
Update the Count for SE
************************/
SET @varLogMsg = '834 Update Count for SE'
					
EXEC sp_834_UpdateCountForSE		@intEmployersID, 
									@intJobsID


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg	


/************************
Update the SE Count for the Product 2 terms (in 2nd loop) and Medical is active
************************/
DECLARE @intSECountAdj as int

SELECT	@intSECountAdj	= Count(*)
FROM	DataOut834DTP A
INNER JOIN DataOut834HD B 	ON 	A.mapJobsID = B.mapJobsID
			 	AND 	ISNULL(A.MapperID,'306B1ADA-59A6-43E5-89C0-E8322BB5D98F') = ISNULL(B.MapperID,'306B1ADA-59A6-43E5-89C0-E8322BB5D98F') 
WHERE	A.mapJobsID = @intJobsID
AND	A.mapSegmentID = 48
AND	B.mapSegmentID = 47
AND	A.ParentRecordID IS NULL
AND ISNULL(A.ProductBAFFCode,'') = '2'
AND ISNULL(B.ProductBAFFCode,'') = '1'
AND ISNULL(A.LoopRepeatCount,'') = 1
AND	ISNULL(B.LoopRepeatCount,'') = 0
AND	B.IncludeInFile = 1
AND A.IncludeInFile = 1


UPDATE	DataOut834SE
SET		SE01_Number_Of_Inc_Segs = SE01_Number_Of_Inc_Segs - @intSECountAdj
WHERE	mapJobsID = @intJobsID


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 10 THEN 'Error There was a Problem with ' + @varLogMsg
			ELSE 'General Error at ' + Cast(@intError as varchar)
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	
	/*************************************************************************
		Log Error and Conclude Job Logging to mapDataProcessorMonitor
	*************************************************************************/
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, 'Error', @varMessage, 0, 0
	
	
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
