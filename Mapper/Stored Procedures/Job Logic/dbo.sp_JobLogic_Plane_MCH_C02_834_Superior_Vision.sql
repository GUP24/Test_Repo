CREATE PROCEDURE stage.sp_JobLogic_Plane_MCH_C02_834_Superior_Vision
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
Purpose :	This Proc will run Job specific logic for the 834 data feed from **Employer** to **Carrier**

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Bobby Viall			11/05/2008	created for TD #3175

History:	Bobby Viall			10/27/2009	TD #3624 - changed hardcoded dates for 2009 AE
			Sean Macklin		03-Nov-2010	TD #106769 - changed hardcoded dates for 2010 AE
			Sean Macklin		14-Oct-2011	TD #139349 - changed hardcoded dates for 2011 AE

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 10011
SET		@intJobsID 			= 1272
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0

EXEC 	[dbo].[sp_JobLogic_Plane_MCH_C02_834_Superior_Vision]	@intEmployersID, 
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

	SET 	@intEmployersID		= 10011
	SET		@intJobsID 			= 1272
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET	@intFileLoadLogID = @intLogLoadID

SET @varStoredProc = 'sp_JobLogic_Plane_MCH_C02_834_Superior_Vision'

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
										@varISA05 = '30', 
										@varISA06 = '010278678      ', 
										@varISA07 = 'ZZ', 
										@varISA08 = '133741352      ', 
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
										@varGS03 = '133741352', 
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
													@varREF02 = '028653-01', 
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


/*******************
	1000 A - Sponsor Name
*******************/
SET @varLogMsg = '834 Loop 1000 Mapping'

EXEC sp_834_InsertN1_1000A_SponsorName	@intEmployersID, @intJobsID, @intLogLoadID, @intTestMode, 
										'P5', 			--@varN101, 
										'MCH Odessa', 		--@varN102, 
										'ZZ', 			--@varN103, 
										'MCH Odessa', 		--@varN104, 
										@numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID
	
									
/*******************
	1000 B - Payer Name
*******************/
EXEC sp_834_InsertN1_1000B_PayerName	@intEmployersID, @intJobsID, @intLogLoadID, @intTestMode, 
										'IN', 			--@varN101, 
										'SVS',	--@varN102, 
										'FI',			--@varN103, 
										'133741352',		--@varN104, 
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

--Remove EEs with SSNs starting with 99999
UPDATE 	INS
SET 	INS.IncludeInFile				= 59
FROM 	DataOut834INS INS
INNER JOIN DataOut834REF REF
	ON 	INS.mapJobsID					= REF.mapJobsID
	AND INS.PersonsMapperID				= REF.PersonsMapperID
WHERE 	INS.mapJobsID					= @intJobsID
	AND INS.IsSubscriber				= 1
	AND	INS.IncludeInFile				= 1
	AND LEFT(REF02_Reference_Ident,5)	= '99999'

-- Propagate flag to all segments.  
EXEC sp_834_ChangeIncludeInFileFlag @intEmployersID, @intJobsID, 'DataOut834INS', 188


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
	And		IsNull (BAFFEC.CoverageLevelsID,'6') Not In ('6','7')		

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
	And		IsNull (BAFFEC.CoverageLevelsID,'') <> '7'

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
	And		IsNull (BAFFEC.CoverageLevelsID,'6') Not In ('6','7')		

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
	And		IsNull (BAFFEC.CoverageLevelsID,'6') Not In ('6','7')		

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
	And		IsNull (BAFFEC.CoverageLevelsID,'6') Not In ('6','7')		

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
	And		IsNull (BAFFEC.CoverageLevelsID,'6') Not In ('6','7')		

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
	And		IsNull (BAFFEC.CoverageLevelsID,'6') Not In ('6','7')		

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
	And		IsNull (BAFFEC.CoverageLevelsID,'6') Not In ('6','7')		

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
	And		IsNull (BAFFEC.CoverageLevelsID,'6') Not In ('6','7')		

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
	And		IsNull (BAFFEC.CoverageLevelsID,'6') Not In ('6','7')		
			
	UPDATE 	DTP348
	SET		[DTP03_Date_Time_Period]			=	Case BAFFEC.CoverageLevelsID
														When '6' Then 20120101
														When '7' Then 20110101
													End
	FROM	DataOut834DTP DTP348
	Inner Join DataOutSingleBAFFEmployees BAFFEM
		ON BAFFEM.mapJobsID = DTP348.mapJobsID
		AND BAFFEM.MapperID = DTP348.MapperID
	INNER JOIN DataOutSingleBAFFEmployeeCoverage BAFFEC	
		ON BAFFEM.mapJobsID = BAFFEC.mapJobsID
		AND BAFFEM.MapperID = BAFFEC.MapperID
		And BAFFEC.ProductsID = DTP348.ProductBAFFCode
		And BAFFEC.OptionsID = DTP348.OptionBAFFCode
	WHERE	DTP348.mapJobsID					= @intJobsID
	AND		DTP348.DTP01_Date_Time_Qualifier	= '348'
	AND		DTP348.IncludeInFile				= 1
	And		IsNull (DTP348.ActionFlag,'') = 'T'
	And		DTP348.OptionBAFFCode = '1' 
	And		IsNull (BAFFEC.CoverageLevelsID,'') In ('6','7')		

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
		And BAFFEC.OptionsID = DTP349.OptionBAFFCode
	WHERE	DTP349.mapJobsID					= @intJobsID
	AND		DTP349.DTP01_Date_Time_Qualifier	= '349'
	AND		DTP349.IncludeInFile				= 1
	And		IsNull (DTP349.ActionFlag,'') = 'T'
	And		DTP349.OptionBAFFCode = '1' 
	And		IsNull (BAFFEC.CoverageLevelsID,'') = '7'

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
	And		IsNull (BAFFEC.CoverageLevelsId,'6') In ('6','7')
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
