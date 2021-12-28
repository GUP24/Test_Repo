CREATE PROCEDURE stage.sp_JobLogic_Plane_MCH_Odessa_C01_834_Core_Allied_Health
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
Purpose :	This Proc will run Job specific logic for the 834 
			data feed from **MCH Odessa** to **Aetna**

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Richard W. Collins			10/31/2008	TD #3170

History:	Bobby Viall					10/27/2009	TD #3623 - changed hardcoded dates for 2009 AE
			Sean Macklin				08-Nov-2010	TD #10624 - changed hardcoded dates for 2010 AE
			Sean Macklin				24-Oct-2010	QC #140266 - changed hardcoded dates for 2011 AE

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 10008
SET		@intJobsID 			= 1263
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0

EXEC 	[dbo].[sp_JobLogic_Plane_MCH_Odessa_C01_834_Core_Allied_Health]	@intEmployersID, 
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

DECLARE	@intFileLoadLogID		int

/*
	DECLARE	@intEmployersID		int
	DECLARE	@intJobsID			int
	DECLARE	@intLogLoadID		int
	DECLARE	@intTestMode		int
	DECLARE	@intAuditMode		int
	DECLARE	@intTrackChanges	int

	SET 	@intEmployersID		= 10008
	SET		@intJobsID 			= 1263
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 1
	SET		@intTrackChanges	= 1
*/


SET NOCOUNT ON

SET	@intFileLoadLogID = @intLogLoadID

SET @varStoredProc = 'sp_JobLogic_Plane_MCH_Odessa_C01_834_Core_Allied_Health'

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
										@varISA06 = '010278678', 
										@varISA07 = 'ZZ', 
										@varISA08 = '36-3086057', 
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
										@varGS03 = '36-3086057', 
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


EXEC sp_dp_LogDataProcessorState 		@intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg		


/*********************
	BGN
*********************/
SET @varLogMsg = '834 Transaction Set Policy'	

EXEC sp_834_InsertREF_TransactionSetPolicyNumber	@intEmployersID, @intJobsID, 
													@intLogLoadID, @intTestMode, 
													@varREF02 = 'A09100', 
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

													
/******************
	DTP - File Effective Date
******************/
SET @varLogMsg = '834 File Effective Date'

DECLARE @varCurrentDate DateTime
SET @varCurrentDate = CONVERT(varchar, GETDATE(), 112)

EXEC sp_834_InsertDTP_FileEffectiveDate		@intEmployersID, @intJobsID, @intLogLoadID, @intTestMode,
											@varDTP01		= '303',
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


/*******************
	1000 A - Sponsor Name
*******************/
SET @varLogMsg = '834 Loop 1000 Mapping'

EXEC sp_834_InsertN1_1000A_SponsorName	@intEmployersID, @intJobsID, @intLogLoadID, @intTestMode, 
										'P5', 			--@varN101, 
										'Medical Center Hospital', 		--@varN102, 
										'ZZ', 			--@varN103, 
										'999999999', 		--@varN104, 
										@numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID
	
									
/*******************
	1000 B - Payer Name
*******************/
EXEC sp_834_InsertN1_1000B_PayerName	@intEmployersID, @intJobsID, @intLogLoadID, @intTestMode, 
										'IN', 			--@varN101, 
										'Allied Benefit Systems Inc',	--@varN102, 
										'FI',			--@varN103, 
										'36-3086057',		--@varN104, 
										@numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID
					

/*******************
	1000 C - TPA / Broker Name
*******************/
EXEC @num1000C = sp_834_InsertN1_1000C_TPABrokerName	@intEmployersID, @intJobsID, @intLogLoadID, @intTestMode, 
														'TV',			--@varN101, 
														'UNUM PLANE.BIZ',	--@varN102, 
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


SET @varLogMsg = '834 Pre Track Changes Job Logic'


DECLARE @intPbBeforeElections		int

EXEC	sp_mapGetDBRegValue 	
				@intEmployersID, 
				@intJobsID, 
				'pbBeforeElections',  	
				@intPbBeforeElections OUTPUT

IF(ISNULL(@intPbBeforeElections,'') = '1')
BEGIN
	UPDATE 	DTP348
	SET		DTP03_Date_Time_Period				= '20111231'
	FROM	DataOut834DTP DTP348
	WHERE	DTP348.mapJobsID					= @intJobsID
	AND		DTP348.DTP01_Date_Time_Qualifier	= '348'
	AND		DTP348.IncludeInFile				= 1

	UPDATE 	DTP356
	SET		DTP03_Date_Time_Period				= '20110101'
	FROM	DataOut834DTP DTP356
	WHERE	DTP356.mapJobsID					= @intJobsID
	AND		DTP356.DTP01_Date_Time_Qualifier	= '356'
	AND		DTP356.IncludeInFile				= 1
END
ELSE	
BEGIN

	UPDATE 	DTP348
	SET		DTP03_Date_Time_Period				= 20120101
	FROM	DataOut834DTP DTP348
	WHERE	DTP348.mapJobsID					= @intJobsID
	AND		DTP348.DTP01_Date_Time_Qualifier	= '348'
	AND		DTP348.IncludeInFile				= 1

	UPDATE 	DTP356
	SET		DTP03_Date_Time_Period				= '20120101'
	FROM	DataOut834DTP DTP356
	WHERE	DTP356.mapJobsID					= @intJobsID
	AND		DTP356.DTP01_Date_Time_Qualifier	= '356'
	AND		DTP356.IncludeInFile				= 1
END

/*
-- Update ECH Coverage for Employee + child
UPDATE 	HD
SET		HD05_Coverage_Level_Code = 'ECH'
FROM	DataOut834HD HD
		INNER JOIN DataOutSingleBAFFEmployees BAFFEM
			ON 	HD.[mapJobsID] = BAFFEM.[mapJobsID]
			AND	HD.[PersonsID] = BAFFEM.[PersonsID]
		INNER JOIN DataOutSingleBAFFDependents BAFFDE
			ON 	BAFFEM.[mapJobsID] = BAFFDE.[mapJobsID]
			AND	BAFFEM.[PersonsID] = BAFFDE.[PersonsID]
WHERE	HD.[mapJobsID] = @intJobsID
AND		BAFFDE.[DependentRelationid] = 1
AND		HD05_Coverage_Level_Code = 'ESP'


-- Update Member Identification Number from carrier table (file provided on TD)
-- for both REF 23 and REF ZZ

UPDATE	DOREF
SET		REF02_Reference_Ident = c.[REF23]
FROM	DataOut834REF DOREF
		INNER JOIN carMCHC01REF23ZZ c
			ON c.[SSN] = DOREF.[REF02_Reference_Ident]
			AND DOREF.[AdditionalInformation] = '23'
			AND DOREF.[mapSegmentID] = 12
WHERE	DOREF.[mapJobsID] = @intJobsID


UPDATE	DOREF
SET		REF02_Reference_Ident = c.[REFZZ]
FROM	DataOut834REF DOREF
		INNER JOIN carMCHC01REF23ZZ c
			ON c.[SSN] = DOREF.[REF02_Reference_Ident]
			AND DOREF.[AdditionalInformation] = 'ZZ'
			AND DOREF.[mapSegmentID] = 12
WHERE	DOREF.[mapJobsID] = @intJobsID
*/

UPDATE	DOREF
SET		REF02_Reference_Ident = Case
									When DOREF.ProductBAFFCode = 1 And DOREF.OptionBAFFCode = 4 Then 'A09100'
									When DOREF.ProductBAFFCode = 1 And DOREF.OptionBAFFCode = 2 Then 'A09100A'
									When DOREF.ProductBAFFCode = 1 And DOREF.OptionBAFFCode = 3 Then 'A09100B'
									When DOREF.ProductBAFFCode = 1 And DOREF.OptionBAFFCode = 1 Then 'A09100C'
									When DOREF.ProductBAFFCode = 2 And DOREF.OptionBAFFCode = 1 Then 'A09100D'
									Else 'A09100'
								End,
		IncludeInFile = Case
							When	DOREF.ProductBAFFCode = 2
								And Exists (Select * From DataOut834REF DOREF2
											Where	DOREF2.mapJobsID = DOREF.mapJobsID
												And	DOREF2.REF01_Reference_Ident_Qual = '1L'
												And	DOREF2.mapEmployersID = DOREF.mapEmployersID 
												And	DOREF2.mapFileLoadLogID = DOREF.mapFileLoadLogID 
												And	DOREF2.MapperID = DOREF.MapperID 
												And DOREF2.ProductBAFFCode = 1) Then 99
							Else DOREF.IncludeInFile
						End
FROM	DataOut834REF DOREF
WHERE	DOREF.[mapJobsID] = @intJobsID
AND		DOREF.REF01_Reference_Ident_Qual = '1L'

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

SET @varLogMsg = '834 Post Track Changes Job Logic'

--Remove Term Records
	Update DO
		Set DO.IncludeInFile	=	99
	From DataOut834DMG DO
	Left Outer Join DataOutSingleBAFFEmployees BAFFEM
		ON BAFFEM.mapJobsID = DO.mapJobsID
		AND BAFFEM.MapperID = DO.MapperID
	Left Outer JOIN DataOutSingleBAFFEmployeeCoverage BAFFEC	
		ON BAFFEM.mapJobsID = BAFFEC.mapJobsID
		AND BAFFEM.MapperID = BAFFEC.MapperID
		And BAFFEC.ProductsID = DO.ProductBAFFCode
		And BAFFEC.OptionsID = DO.OptionBAFFCode
	WHERE	DO.mapJobsID					= @intJobsID
	AND		DO.IncludeInFile				= 1
	And		IsNull (DO.ActionFlag,'') = 'T'
	And		DO.OptionBAFFCode = '1' 
	And		IsNull (BAFFEC.CoverageLevelsID,'5') Not In ('5','6')		

	Update DO
		Set DO.IncludeInFile	=	99
	From DataOut834DTP DO
	Left Outer Join DataOutSingleBAFFEmployees BAFFEM
		ON BAFFEM.mapJobsID = DO.mapJobsID
		AND BAFFEM.MapperID = DO.MapperID
	Left Outer JOIN DataOutSingleBAFFEmployeeCoverage BAFFEC	
		ON BAFFEM.mapJobsID = BAFFEC.mapJobsID
		AND BAFFEM.MapperID = BAFFEC.MapperID
		And BAFFEC.ProductsID = DO.ProductBAFFCode
		And BAFFEC.OptionsID = DO.OptionBAFFCode
	WHERE	DO.mapJobsID					= @intJobsID
	AND		DO.IncludeInFile				= 1
	And		IsNull (DO.ActionFlag,'') = 'T'
	And		DO.OptionBAFFCode = '1' 
	And		DO.DTP01_Date_Time_Qualifier = '349'
	And		IsNull (BAFFEC.CoverageLevelsID,'6') <> '6'

	Update DO
		Set DO.IncludeInFile	=	99
	From DataOut834DTP DO
	Left Outer Join DataOutSingleBAFFEmployees BAFFEM
		ON BAFFEM.mapJobsID = DO.mapJobsID
		AND BAFFEM.MapperID = DO.MapperID
	Left Outer JOIN DataOutSingleBAFFEmployeeCoverage BAFFEC	
		ON BAFFEM.mapJobsID = BAFFEC.mapJobsID
		AND BAFFEM.MapperID = BAFFEC.MapperID
		And BAFFEC.ProductsID = DO.ProductBAFFCode
		And BAFFEC.OptionsID = DO.OptionBAFFCode
	WHERE	DO.mapJobsID					= @intJobsID
	AND		DO.IncludeInFile				= 1
	And		IsNull (DO.ActionFlag,'') = 'T'
	And		DO.OptionBAFFCode = '1' 
	And		DO.DTP01_Date_Time_Qualifier <> '349'
	And		IsNull (BAFFEC.CoverageLevelsID,'5') Not In ('5','6')		

	Update DO
		Set DO.IncludeInFile	=	99
	From DataOut834HD DO
	Left Outer Join DataOutSingleBAFFEmployees BAFFEM
		ON BAFFEM.mapJobsID = DO.mapJobsID
		AND BAFFEM.MapperID = DO.MapperID
	Left Outer JOIN DataOutSingleBAFFEmployeeCoverage BAFFEC	
		ON BAFFEM.mapJobsID = BAFFEC.mapJobsID
		AND BAFFEM.MapperID = BAFFEC.MapperID
		And BAFFEC.ProductsID = DO.ProductBAFFCode
		And BAFFEC.OptionsID = DO.OptionBAFFCode
	WHERE	DO.mapJobsID					= @intJobsID
	AND		DO.IncludeInFile				= 1
	And		IsNull (DO.ActionFlag,'') = 'T'
	And		DO.OptionBAFFCode = '1' 
	And		IsNull (BAFFEC.CoverageLevelsID,'5') Not In ('5','6')		

	Update DO
		Set DO.IncludeInFile	=	99
	From DataOut834INS DO
	Left Outer Join DataOutSingleBAFFEmployees BAFFEM
		ON BAFFEM.mapJobsID = DO.mapJobsID
		AND BAFFEM.MapperID = DO.MapperID
	Left Outer JOIN DataOutSingleBAFFEmployeeCoverage BAFFEC	
		ON BAFFEM.mapJobsID = BAFFEC.mapJobsID
		AND BAFFEM.MapperID = BAFFEC.MapperID
		And BAFFEC.ProductsID = DO.ProductBAFFCode
		And BAFFEC.OptionsID = DO.OptionBAFFCode
	WHERE	DO.mapJobsID					= @intJobsID
	AND		DO.IncludeInFile				= 1
	And		IsNull (DO.ActionFlag,'') = 'T'
	And		DO.OptionBAFFCode = '1' 
	And		IsNull (BAFFEC.CoverageLevelsID,'5') Not In ('5','6')		

	Update DO
		Set DO.IncludeInFile	=	99
	From DataOut834N3 DO
	Left Outer Join DataOutSingleBAFFEmployees BAFFEM
		ON BAFFEM.mapJobsID = DO.mapJobsID
		AND BAFFEM.MapperID = DO.MapperID
	Left Outer JOIN DataOutSingleBAFFEmployeeCoverage BAFFEC	
		ON BAFFEM.mapJobsID = BAFFEC.mapJobsID
		AND BAFFEM.MapperID = BAFFEC.MapperID
		And BAFFEC.ProductsID = DO.ProductBAFFCode
		And BAFFEC.OptionsID = DO.OptionBAFFCode
	WHERE	DO.mapJobsID					= @intJobsID
	AND		DO.IncludeInFile				= 1
	And		IsNull (DO.ActionFlag,'') = 'T'
	And		DO.OptionBAFFCode = '1' 
	And		IsNull (BAFFEC.CoverageLevelsID,'5') Not In ('5','6')		

	Update DO
		Set DO.IncludeInFile	=	99
	From DataOut834N4 DO
	Left Outer Join DataOutSingleBAFFEmployees BAFFEM
		ON BAFFEM.mapJobsID = DO.mapJobsID
		AND BAFFEM.MapperID = DO.MapperID
	Left Outer JOIN DataOutSingleBAFFEmployeeCoverage BAFFEC	
		ON BAFFEM.mapJobsID = BAFFEC.mapJobsID
		AND BAFFEM.MapperID = BAFFEC.MapperID
		And BAFFEC.ProductsID = DO.ProductBAFFCode
		And BAFFEC.OptionsID = DO.OptionBAFFCode
	WHERE	DO.mapJobsID					= @intJobsID
	AND		DO.IncludeInFile				= 1
	And		IsNull (DO.ActionFlag,'') = 'T'
	And		DO.OptionBAFFCode = '1' 
	And		IsNull (BAFFEC.CoverageLevelsID,'5') Not In ('5','6')		

	Update DO
		Set DO.IncludeInFile	=	99
	From DataOut834NM1 DO
	Left Outer Join DataOutSingleBAFFEmployees BAFFEM
		ON BAFFEM.mapJobsID = DO.mapJobsID
		AND BAFFEM.MapperID = DO.MapperID
	Left Outer JOIN DataOutSingleBAFFEmployeeCoverage BAFFEC	
		ON BAFFEM.mapJobsID = BAFFEC.mapJobsID
		AND BAFFEM.MapperID = BAFFEC.MapperID
		And BAFFEC.ProductsID = DO.ProductBAFFCode
		And BAFFEC.OptionsID = DO.OptionBAFFCode
	WHERE	DO.mapJobsID					= @intJobsID
	AND		DO.IncludeInFile				= 1
	And		IsNull (DO.ActionFlag,'') = 'T'
	And		DO.OptionBAFFCode = '1' 
	And		IsNull (BAFFEC.CoverageLevelsID,'5') Not In ('5','6')		

	Update DO
		Set DO.IncludeInFile	=	99
	From DataOut834PER DO
	Left Outer Join DataOutSingleBAFFEmployees BAFFEM
		ON BAFFEM.mapJobsID = DO.mapJobsID
		AND BAFFEM.MapperID = DO.MapperID
	Left Outer JOIN DataOutSingleBAFFEmployeeCoverage BAFFEC	
		ON BAFFEM.mapJobsID = BAFFEC.mapJobsID
		AND BAFFEM.MapperID = BAFFEC.MapperID
		And BAFFEC.ProductsID = DO.ProductBAFFCode
		And BAFFEC.OptionsID = DO.OptionBAFFCode
	WHERE	DO.mapJobsID					= @intJobsID
	AND		DO.IncludeInFile				= 1
	And		IsNull (DO.ActionFlag,'') = 'T'
	And		DO.OptionBAFFCode = '1' 
	And		IsNull (BAFFEC.CoverageLevelsID,'5') Not In ('5','6')		

	Update DO
		Set DO.IncludeInFile	=	99
	From DataOut834REF DO
	Left Outer Join DataOutSingleBAFFEmployees BAFFEM
		ON BAFFEM.mapJobsID = DO.mapJobsID
		AND BAFFEM.MapperID = DO.MapperID
	Left Outer JOIN DataOutSingleBAFFEmployeeCoverage BAFFEC	
		ON BAFFEM.mapJobsID = BAFFEC.mapJobsID
		AND BAFFEM.MapperID = BAFFEC.MapperID
		And BAFFEC.ProductsID = DO.ProductBAFFCode
		And BAFFEC.OptionsID = DO.OptionBAFFCode
	WHERE	DO.mapJobsID					= @intJobsID
	AND		DO.IncludeInFile				= 1
	And		IsNull (DO.ActionFlag,'') = 'T'
	And		DO.OptionBAFFCode = '1' 
	And		IsNull (BAFFEC.CoverageLevelsID,'5') Not In ('5','6')		
			
	UPDATE 	DTP348
	SET		[DTP03_Date_Time_Period]			=	Case BAFFEC.CoverageLevelsID
														When '5' Then 20120101
														When '6' Then 20110101
													End
	FROM	DataOut834DTP DTP348
	Inner Join DataOutSingleBAFFEmployees BAFFEM
		ON BAFFEM.mapJobsID = DTP348.mapJobsID
		AND BAFFEM.MapperID = DTP348.MapperID
	INNER JOIN DataOutSingleBAFFEmployeeCoverage BAFFEC	
		ON BAFFEM.mapJobsID = BAFFEC.mapJobsID
		AND BAFFEM.MapperID = BAFFEC.MapperID
		And BAFFEC.ProductsID = DTP348.ProductBAFFCode
--		And BAFFEC.OptionsID = DTP348.OptionBAFFCode
	WHERE	DTP348.mapJobsID					= @intJobsID
	AND		DTP348.DTP01_Date_Time_Qualifier	= '348'
	AND		DTP348.IncludeInFile				= 1
	And		IsNull (DTP348.ActionFlag,'') = 'T'
	And		DTP348.OptionBAFFCode = '1' 
	And		IsNull (BAFFEC.CoverageLevelsID,'') In ('5','6')		

	UPDATE 	DTP349
	SET		[DTP03_Date_Time_Period]			=	20111231
	FROM	DataOut834DTP DTP349
	Inner Join DataOutSingleBAFFEmployees BAFFEM
		ON BAFFEM.mapJobsID = DTP349.mapJobsID
		AND BAFFEM.MapperID = DTP349.MapperID
	INNER JOIN DataOutSingleBAFFEmployeeCoverage BAFFEC	
		ON BAFFEM.mapJobsID = BAFFEC.mapJobsID
		AND BAFFEM.MapperID = BAFFEC.MapperID
		And BAFFEC.ProductsID = DTP349.ProductBAFFCode
--		And BAFFEC.OptionsID = DTP349.OptionBAFFCode
	WHERE	DTP349.mapJobsID					= @intJobsID
	AND		DTP349.DTP01_Date_Time_Qualifier	= '349'
	AND		DTP349.IncludeInFile				= 1
	And		IsNull (DTP349.ActionFlag,'') = 'T'
	And		DTP349.OptionBAFFCode = '1' 
	And		IsNull (BAFFEC.CoverageLevelsID,'') = '6'


	UPDATE	DOREF
	SET		REF02_Reference_Ident = Case
										When BAFFEC.ProductsID = 1 And BAFFEC.OptionsID = 4 Then 'A09100'
										When BAFFEC.ProductsID = 1 And BAFFEC.OptionsID = 2 Then 'A09100A'
										When BAFFEC.ProductsID = 1 And BAFFEC.OptionsID = 3 Then 'A09100B'
										When BAFFEC.ProductsID = 1 And BAFFEC.OptionsID = 1 Then 'A09100C'
										When BAFFEC.ProductsID = 2 And BAFFEC.OptionsID = 1 Then 'A09100D'
										Else 'A09100'
									End
	FROM	DataOut834REF DOREF
	Left Outer Join DataOutSingleBAFFEmployees BAFFEM
		ON BAFFEM.mapJobsID = DOREF.mapJobsID
		AND BAFFEM.MapperID = DOREF.MapperID
	Left Outer JOIN DataOutSingleBAFFEmployeeCoverage BAFFEC	
		ON BAFFEM.mapJobsID = BAFFEC.mapJobsID
		AND BAFFEM.MapperID = BAFFEC.MapperID
		And BAFFEC.ProductsID = DOREF.ProductBAFFCode
	WHERE	DOREF.mapJobsID					= @intJobsID
	AND		DOREF.IncludeInFile				= 1
	And		IsNull (DOREF.ActionFlag,'') = 'T'
	And		DOREF.REF01_Reference_Ident_Qual = '1L'
	And		IsNull (BAFFEC.CoverageLevelsID,'') = '6'

	UPDATE 	HD
	SET		HD01_Maintenance_Type_Code = '030'
	FROM	DataOut834HD HD
	Left Outer Join DataOutSingleBAFFEmployees BAFFEM
		ON BAFFEM.mapJobsID = HD.mapJobsID
		AND BAFFEM.MapperID = HD.MapperID
	Left Outer JOIN DataOutSingleBAFFEmployeeCoverage BAFFEC	
		ON BAFFEM.mapJobsID = BAFFEC.mapJobsID
		AND BAFFEM.MapperID = BAFFEC.MapperID
		And BAFFEC.ProductsID = HD.ProductBAFFCode
		And BAFFEC.OptionsID = HD.OptionBAFFCode
	WHERE	HD.[mapJobsID] = @intJobsID
	And		HD.ActionFlag = 'T'
	And		HD.OptionBAFFCode = '1' 
	And		IsNull (BAFFEC.CoverageLevelsId,'5') In ('5','6')
	AND		HD.IncludeInFile				= 1

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg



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

Update dataout834iea
	Set ParentRecordId = @numIsaRecordID
From dataout834iea
where mapjobsid = @intJobsID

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
