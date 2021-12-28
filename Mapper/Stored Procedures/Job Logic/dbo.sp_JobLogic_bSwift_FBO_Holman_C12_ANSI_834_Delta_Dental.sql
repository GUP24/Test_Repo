CREATE PROCEDURE	stage.sp_JobLogic_bSwift_FBO_Holman_C12_ANSI_834_Delta_Dental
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
Purpose :	This Proc will run job-specific logic for the 834_BATL data feed from **Employer** to **Carrier**

Inputs  :   ClientID
			JobID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Bobby Viall			04/06/2011

History	:	

Notes	:		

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

DECLARE @vsql  					varchar(1000)

DECLARE @varStoredProc			varchar(200)
DECLARE @varLogMsg				varchar(500)
DECLARE	@vcRegValue				varchar(255)

/*
	DECLARE	@intClientID		int
	DECLARE	@intJobID			int
	DECLARE	@intJobRunLogID		int
	DECLARE	@intTestMode		int
	DECLARE	@intAuditMode		int
	DECLARE	@intTrackChanges	int

	SET 	@intClientID		= 7002
	SET		@intJobID 			= 1490
	SET		@intJobRunLogID		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET @varStoredProc	= 'sp_JobLogic_bSwift_FBO_Holman_C12_ANSI_834_Delta_Dental'
	
	
SET @varLogMsg = 'sp_834_GetInterchangeCtrlNumber'	

EXEC sp_834_DataIO_GetInterchangeCtrlNumber 	@intClientID, 
												@intJobID,
												@intJobRunLogID, 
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

EXEC @numIsaRecordID = sp_834_DataIO_InsertISA	@intClientID, @intJobID, @intSystemID, @intJobRunLogID, @intTestMode,
												@varISA01 = '00', 
												@varISA02 = '          ', 
												@varISA03 = '00', 
												@varISA04 = '          ', 
												@varISA05 = 'ZZ', 
												@varISA06 = 'HOLMAN', 
												@varISA07 = 'ZZ', 
												@varISA08 = '942411167', 
												@varISA11 = 'U', 
												@varISA12 = '00401', 
												@varISA13 = @varIsaID, 
												@varISA14 = '1', 
												@varISA16 = ':'


/************************
	GS
************************/
EXEC @numGsRecordID = sp_834_DataIO_InsertGS	@intClientID, @intJobID, @intSystemID, @intJobRunLogID, @intTestMode,
												@varGS01			= 'BE', 
												@varGS02			= 'HOLMAN', 
												@varGS03			= '942411167', 
												@varGS06			= @varGsID, 
												@varGS07			= 'X', 
												@varGS08			= '004010X095A1', 
												@numIsaRecordID		= @numIsaRecordID, 
												@numParentRecordID	= @numIsaRecordID
	

/***********************
	ST
***********************/
EXEC @numStRecordID = sp_834_DataIO_InsertST	@intClientID, @intJobID, @intSystemID, @intJobRunLogID, @intTestMode,
												@varST02			= @varStID, 
												@numIsaRecordID		= @numIsaRecordID, 
												@numGsRecordID		= @numGsRecordID, 
												@numParentRecordID	= @numGsRecordID


/*********************
	BGN
*********************/
EXEC sp_834_DataIO_InsertBGN					@intClientID, @intJobID, @intSystemID, @intJobRunLogID, @intTestMode,
												@varBGN01			= '00', 
												@varBGN08			= @varBGN08, 
												@intSendTimeCode	= 1, 
												@numIsaRecordID		= @numIsaRecordID, 
												@numGsRecordID		= @numGsRecordID, 
												@numStRecordID		= @numStRecordID, 
												@numParentRecordID	= @numStRecordID
	

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState 		@intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg		


/*********************
	REF
*********************/
SET @varLogMsg = '834 Transaction Set Policy'	

EXEC sp_834_DataIO_InsertREF_TransactionSetPolicyNumber		@intClientID, @intJobID, @intSystemID, @intJobRunLogID, @intTestMode, 
															@varREF02			= '000000000000PM0638', 
															@numIsaRecordID		= @numIsaRecordID, 
															@numGsRecordID		= @numGsRecordID, 
															@numStRecordID		= @numStRecordID, 
															@numParentRecordID	= @numStRecordID						

							
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END
	
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg								

													
/************************************
	DTP - File Effective Date
************************************/
SET		@varLogMsg = '834 File Effective Date'

DECLARE @varCurrentDate DateTime
SET		@varCurrentDate = CONVERT(varchar, GETDATE(), 112)

EXEC sp_834_DataIO_InsertDTP_FileEffectiveDate		@intClientID, @intJobID, @intSystemID, @intJobRunLogID, @intTestMode,
													@varDTP01			= '382',
													@varDTP03			= @varCurrentDate,
													@numIsaRecordID 	= @numIsaRecordID, 
													@numGsRecordID 		= @numGsRecordID, 
													@numStRecordID 		= @numStRecordID, 
													@numParentRecordID 	= @numStRecordID


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, 	@varLogMsg							


/*************************************
	1000 A - Sponsor Name
*************************************/
SET @varLogMsg = '834 Loop 1000 Mapping'

EXEC sp_834_DataIO_InsertN1_1000A_SponsorName	@intClientID, @intJobID, @intSystemID, @intJobRunLogID, @intTestMode, 
												'P5', 				--@varN101, 
												'HOLMAN', 			--@varN102, 
												'ZZ', 				--@varN103, 
												'210610247', 		--@varN104, 
												@numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID
	
									
/*************************************
	1000 B - Payer Name
*************************************/
EXEC sp_834_DataIO_InsertN1_1000B_PayerName		@intClientID, @intJobID, @intSystemID, @intJobRunLogID, @intTestMode, 
												'IN', 						--@varN101, 
												'PMI Dental Health Plan',	--@varN102, 
												'FI',						--@varN103, 
												'952641865',				--@varN104, 
												@numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID
					

/*************************************
	1000 C - TPA / Broker Name
*************************************/
EXEC @num1000C = sp_834_DataIO_InsertN1_1000C_TPABrokerName		@intClientID, @intJobID, @intSystemID, @intJobRunLogID, @intTestMode, 
																'TV',						--@varN101, 
																'UnumProvident Campus',						--@varN102, 
																'FI',						--@varN103, 
																'01-0278678',				--@varN104, 
																@numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
						

							
/************************************************
	***************************************
		Insert the Dynamic Mapping Group 1
	***************************************
************************************************/
SET @varLogMsg = 'Dynamic Mapping'

EXEC sp_br_DataIO_DynamicMapping	@intClientID, 
									@intJobID,
									@intSystemID, 
									@intJobRunLogID, 
									1

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg


/*************************************************************************
		834 Conversions
*************************************************************************/
SET @varLogMsg = '834 Conversions for Job'

EXEC sp_834_DataIO_Conversion		@intJobID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg


/*************************************************************************
	834 Field Conversions
*************************************************************************/
SET @varLogMsg = '834 Field Conversions'

EXEC sp_834_DataIO_FieldConversion	@intClientID, @intJobID, @intJobRunLogID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg


/*************************************************************************
	Pre track changes Job Logic  (normally all custom logic done HERE)
*************************************************************************/
SET @varLogMsg = '834 Pre Track Changes Job Logic'


/************************************

	Coding to Add new INS Loops for Policy # changes
	note: This logic was copied from the original C04 interface
	
************************************/


	/*************************************************
		Get MemberID for creating new INS loops
	*************************************************/

	SET @vsql = '
				SELECT 	DISTINCT DO.MemberID
				FROM	DataIO834REF DO
				INNER JOIN 	ArchiveDataIO834REF ADO 	
					ON 	DO.[mapJobID] 				= ADO.[mapJobID]
					AND DO.[MemberID] 				= ADO.[MemberID]
					AND DO.[mapSegmentID]			= ADO.[mapSegmentID]
					AND DO.[REF02_Reference_Ident] != ADO.[REF02_Reference_Ident]
					AND	ISNULL(DO.[AdditionalInformation],''OriginalINS'')  = ISNULL(ADO.[AdditionalInformation],''OriginalINS'')
				WHERE 		DO.[mapJobID] = ' + cast(@intJobID as varchar(10)) + '
					AND 	DO.[mapSegmentID] = 211'


	/*************************************************
		Mark all current INS Loops AdditionalInformation field
		with 'OriginalINS'.  AdditionalInformation field will be used
		to distinguish between INS Loops
	*************************************************/

	EXEC	sp_834_DataIO_MarkAdditionalInfo	@intJobID, 'OriginalINS'


	/*************************************************
		Add new INS loops for the SQL logic in @vsql
		(Policy Number Changes)
	*************************************************/

	EXEC	sp_834_DataIO_AddNew_INS			@intJobID, @vsql, 'OriginalINS', 'NewINS', 'OriginalDupINS'
	

	/************************************************
		Increment the Process Order for the NewINS loop
		to make sure it shows 2nd on the file
	*************************************************/
	SET @varLogMsg = 'Increment the Process Order for the NewINS loop'	

	UPDATE	DO
	SET		DO.[ProcessOrder]			= DO.[ProcessOrder] + 1
	FROM	DataIO834INS DO
	WHERE	DO.[mapJobID]				= @intJobID
		AND	DO.[AdditionalInformation]	= 'NewINS'
		
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
	
	/*************************************************
		Insert DTP 357 Loop for Policy End Date
		(Policy Number Changes)
		Subscriber
	*************************************************/
	SET @varLogMsg = 'Insert DTP 357 Subscriber'	

	INSERT	INTO DataIO834DTP(	
			[mapClientID],
			[mapJobID],
			[mapSystemID],
			[mapJobRunLogID],
			[mapDirectionFlag],			
			[mapActionCode],
			[mapErrorCode],
			[ClientKey],
			[SubscriberID],
			[MemberID],
			[IsSubscriber],			
			[ParentRecordID],
			[mapLoopID],
			[mapSegmentID],
			[mapDMTableID],
			[LoopRepeatCount],
			[SegmentRepeatCount],
			[IsaRecordID],
			[GsRecordID],
			[StRecordID],
			[ProcessOrder],
			[IncludeInFile],
			[ArchiveData],
			[ProductBAFFCode],
			[OptionBAFFCode],
			[CoverageLevelBAFFCode],
			[AdditionalInformation],
			[ClientProductID],
			[ClientOptionID],
			[ClientCoverageLevelID],			
			[DTP01_Date_Time_Qualifier],
			[DTP02_Date_Time_Format_Qual],
			[DTP03_Date_Time_Period]
			)	
			(
	SELECT DISTINCT
			P.[mapClientID],												-- [mapClientID],
			P.[mapJobID],													-- [mapJobID],
			P.[mapSystemID],												-- [mapSystemID],
			P.[mapJobRunLogID],												-- [mapJobRunLogID],
			P.[mapDirectionFlag],											-- [mapDirectionFlag],			
			NULL,															-- [mapActionCode],
			NULL,															-- [mapErrorCode],
			P.[ClientKey],													-- [ClientKey],
			P.[SubscriberID],												-- [SubscriberID],
			P.[MemberID],													-- [MemberID],
			P.[IsSubscriber],												-- [IsSubscriber],			
			P.[ParentRecordID],												-- [ParentRecordID],
			P.[mapLoopID],													-- [mapLoopID],
			P.[mapSegmentID],												-- [mapSegmentID],
			808,															-- [mapDMTableID],
			P.[LoopRepeatCount],											-- [LoopRepeatCount],
			P.[SegmentRepeatCount],											-- [SegmentRepeatCount],
			P.[IsaRecordID],												-- [IsaRecordID],
			P.[GsRecordID],													-- [GsRecordID],
			P.[StRecordID],													-- [StRecordID],
			10,																-- [ProcessOrder],
			P.[IncludeInFile],												-- [IncludeInFile],
			P.[ArchiveData],												-- [ArchiveData],
			P.[ProductBAFFCode],											-- [ProductBAFFCode],
			P.[OptionBAFFCode],												-- [OptionBAFFCode],
			P.[CoverageLevelBAFFCode],										-- [CoverageLevelBAFFCode],
			P.[AdditionalInformation],										-- [AdditionalInformation],
			P.[ClientProductID],											-- [ClientProductID],
			P.[ClientOptionID],												-- [ClientOptionID],
			P.[ClientCoverageLevelID],										-- [ClientCoverageLevelID],			
			'357',															-- [DTP01_Date_Time_Qualifier],
			'D8',															-- [DTP02_Date_Time_Format_Qual],
			Convert(varchar,dbo.mapGetLastDayOfCurrentMonth (ME.[LocationEffectiveDate]),112)	-- [DTP03_Date_Time_Period]
	FROM 	DataIO834DTP P 
	INNER JOIN	DataIOMember ME 
		ON 	P.[mapJobID] 				= ME.[mapJobID]
		AND	P.[MemberID]				= ME.[MemberID]
		AND	P.[mapDirectionFlag]		= ME.[mapDirectionFlag]
	WHERE	P.[mapJobID]				= @intJobID
		AND	P.[IsSubscriber]			= 1
		AND	P.[mapSegmentID]			= 214
		AND	P.[AdditionalInformation]	= 'OriginalDupINS'
			)

	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

	/*************************************************
		Insert DTP 357 Loop for Policy End Date
		(Policy Number Changes)
		Dependent
	*************************************************/
	SET @varLogMsg = 'Insert DTP 357 Dependent'	

		INSERT	INTO DataIO834DTP(	
			[mapClientID],
			[mapJobID],
			[mapSystemID],
			[mapJobRunLogID],
			[mapDirectionFlag],			
			[mapActionCode],
			[mapErrorCode],
			[ClientKey],
			[SubscriberID],
			[MemberID],
			[IsSubscriber],			
			[ParentRecordID],
			[mapLoopID],
			[mapSegmentID],
			[mapDMTableID],
			[LoopRepeatCount],
			[SegmentRepeatCount],
			[IsaRecordID],
			[GsRecordID],
			[StRecordID],
			[ProcessOrder],
			[IncludeInFile],
			[ArchiveData],
			[ProductBAFFCode],
			[OptionBAFFCode],
			[CoverageLevelBAFFCode],
			[AdditionalInformation],
			[ClientProductID],
			[ClientOptionID],
			[ClientCoverageLevelID],			
			[DTP01_Date_Time_Qualifier],
			[DTP02_Date_Time_Format_Qual],
			[DTP03_Date_Time_Period]
			)	
			(
	SELECT DISTINCT
			P.[mapClientID],												-- [mapClientID],
			P.[mapJobID],													-- [mapJobID],
			P.[mapSystemID],												-- [mapSystemID],
			P.[mapJobRunLogID],												-- [mapJobRunLogID],
			P.[mapDirectionFlag],											-- [mapDirectionFlag],			
			NULL,															-- [mapActionCode],
			NULL,															-- [mapErrorCode],
			P.[ClientKey],													-- [ClientKey],
			P.[SubscriberID],												-- [SubscriberID],
			P.[MemberID],													-- [MemberID],
			P.[IsSubscriber],												-- [IsSubscriber],			
			P.[ParentRecordID],												-- [ParentRecordID],
			P.[mapLoopID],													-- [mapLoopID],
			P.[mapSegmentID],												-- [mapSegmentID],
			809,															-- [mapDMTableID],
			P.[LoopRepeatCount],											-- [LoopRepeatCount],
			P.[SegmentRepeatCount],											-- [SegmentRepeatCount],
			P.[IsaRecordID],												-- [IsaRecordID],
			P.[GsRecordID],													-- [GsRecordID],
			P.[StRecordID],													-- [StRecordID],
			10,																-- [ProcessOrder],
			P.[IncludeInFile],												-- [IncludeInFile],
			P.[ArchiveData],												-- [ArchiveData],
			P.[ProductBAFFCode],											-- [ProductBAFFCode],
			P.[OptionBAFFCode],												-- [OptionBAFFCode],
			P.[CoverageLevelBAFFCode],										-- [CoverageLevelBAFFCode],
			P.[AdditionalInformation],										-- [AdditionalInformation],
			P.[ClientProductID],											-- [ClientProductID],
			P.[ClientOptionID],												-- [ClientOptionID],
			P.[ClientCoverageLevelID],										-- [ClientCoverageLevelID],			
			'357',															-- [DTP01_Date_Time_Qualifier],
			'D8',															-- [DTP02_Date_Time_Format_Qual],
			Convert(varchar,dbo.mapGetLastDayOfCurrentMonth (ME.[LocationEffectiveDate]),112)	-- [DTP03_Date_Time_Period]
	FROM 	DataIO834DTP P 
	INNER JOIN	DataIOMember ME 
		ON 	P.[mapJobID] 				= ME.[mapJobID]
		AND	P.[SubscriberID]			= ME.[MemberID]
		AND	P.[mapDirectionFlag]		= ME.[mapDirectionFlag]
	WHERE	P.[mapJobID]				= @intJobID
		AND	P.[IsSubscriber]			= 0
		AND	P.[mapSegmentID]			= 214
		AND	P.[AdditionalInformation]	= 'OriginalDupINS'
		)

	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
	
		
	/*************************************************
		Insert DTP 349 Loop for Policy End Date
		(Policy Number Changes)
		Subscriber
	*************************************************/
	SET @varLogMsg = 'Insert DTP 349 Subscriber'	

	INSERT	INTO DataIO834DTP(	
			[mapClientID],
			[mapJobID],
			[mapSystemID],
			[mapJobRunLogID],
			[mapDirectionFlag],			
			[mapActionCode],
			[mapErrorCode],
			[ClientKey],
			[SubscriberID],
			[MemberID],
			[IsSubscriber],			
			[ParentRecordID],
			[mapLoopID],
			[mapSegmentID],
			[mapDMTableID],
			[LoopRepeatCount],
			[SegmentRepeatCount],
			[IsaRecordID],
			[GsRecordID],
			[StRecordID],
			[ProcessOrder],
			[IncludeInFile],
			[ArchiveData],
			[ProductBAFFCode],
			[OptionBAFFCode],
			[CoverageLevelBAFFCode],
			[AdditionalInformation],
			[ClientProductID],
			[ClientOptionID],
			[ClientCoverageLevelID],			
			[DTP01_Date_Time_Qualifier],
			[DTP02_Date_Time_Format_Qual],
			[DTP03_Date_Time_Period]
			)	
			(
	SELECT DISTINCT
			P.[mapClientID],												-- [mapClientID],
			P.[mapJobID],													-- [mapJobID],
			P.[mapSystemID],												-- [mapSystemID],
			P.[mapJobRunLogID],												-- [mapJobRunLogID],
			P.[mapDirectionFlag],											-- [mapDirectionFlag],			
			NULL,															-- [mapActionCode],
			NULL,															-- [mapErrorCode],
			P.[ClientKey],													-- [ClientKey],
			P.[SubscriberID],												-- [SubscriberID],
			P.[MemberID],													-- [MemberID],
			P.[IsSubscriber],												-- [IsSubscriber],			
			P.[ParentRecordID],												-- [ParentRecordID],
			P.[mapLoopID],													-- [mapLoopID],
			P.[mapSegmentID],												-- [mapSegmentID],
			812,															-- [mapDMTableID],
			P.[LoopRepeatCount],											-- [LoopRepeatCount],
			P.[SegmentRepeatCount],											-- [SegmentRepeatCount],
			P.[IsaRecordID],												-- [IsaRecordID],
			P.[GsRecordID],													-- [GsRecordID],
			P.[StRecordID],													-- [StRecordID],
			10,																-- [ProcessOrder],
			P.[IncludeInFile],												-- [IncludeInFile],
			P.[ArchiveData],												-- [ArchiveData],
			P.[ProductBAFFCode],											-- [ProductBAFFCode],
			P.[OptionBAFFCode],												-- [OptionBAFFCode],
			P.[CoverageLevelBAFFCode],										-- [CoverageLevelBAFFCode],
			P.[AdditionalInformation],										-- [AdditionalInformation],
			P.[ClientProductID],											-- [ClientProductID],
			P.[ClientOptionID],												-- [ClientOptionID],
			P.[ClientCoverageLevelID],										-- [ClientCoverageLevelID],			
			'349',															-- [DTP01_Date_Time_Qualifier],
			'D8',															-- [DTP02_Date_Time_Format_Qual],
			Convert(varchar,dbo.mapGetLastDayOfCurrentMonth (ME.[LocationEffectiveDate]),112)	-- [DTP03_Date_Time_Period]
	FROM 	DataIO834DTP P 
	INNER JOIN	DataIOMember ME 
		ON 	P.[mapJobID] 				= ME.[mapJobID]
		AND	P.[MemberID]				= ME.[MemberID]
		AND	P.[mapDirectionFlag]		= ME.[mapDirectionFlag]
	WHERE	P.[mapJobID]				= @intJobID
		AND	P.[IsSubscriber]			= 1
		AND	P.[mapSegmentID]			= 248
		AND	P.[AdditionalInformation]	= 'OriginalDupINS'
		)

	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
	
		
	/*************************************************
		Insert DTP 349 Loop for Policy End Date
		(Policy Number Changes)
		Dependent
	*************************************************/
	SET @varLogMsg = 'Insert DTP 349 Dependent'		

	INSERT	INTO DataIO834DTP(	
			[mapClientID],
			[mapJobID],
			[mapSystemID],
			[mapJobRunLogID],
			[mapDirectionFlag],			
			[mapActionCode],
			[mapErrorCode],
			[ClientKey],
			[SubscriberID],
			[MemberID],
			[IsSubscriber],			
			[ParentRecordID],
			[mapLoopID],
			[mapSegmentID],
			[mapDMTableID],
			[LoopRepeatCount],
			[SegmentRepeatCount],
			[IsaRecordID],
			[GsRecordID],
			[StRecordID],
			[ProcessOrder],
			[IncludeInFile],
			[ArchiveData],
			[ProductBAFFCode],
			[OptionBAFFCode],
			[CoverageLevelBAFFCode],
			[AdditionalInformation],
			[ClientProductID],
			[ClientOptionID],
			[ClientCoverageLevelID],			
			[DTP01_Date_Time_Qualifier],
			[DTP02_Date_Time_Format_Qual],
			[DTP03_Date_Time_Period]
			)	
			(
	SELECT DISTINCT
			P.[mapClientID],												-- [mapClientID],
			P.[mapJobID],													-- [mapJobID],
			P.[mapSystemID],												-- [mapSystemID],
			P.[mapJobRunLogID],												-- [mapJobRunLogID],
			P.[mapDirectionFlag],											-- [mapDirectionFlag],			
			NULL,															-- [mapActionCode],
			NULL,															-- [mapErrorCode],
			P.[ClientKey],													-- [ClientKey],
			P.[SubscriberID],												-- [SubscriberID],
			P.[MemberID],													-- [MemberID],
			P.[IsSubscriber],												-- [IsSubscriber],			
			P.[ParentRecordID],												-- [ParentRecordID],
			P.[mapLoopID],													-- [mapLoopID],
			P.[mapSegmentID],												-- [mapSegmentID],
			813,															-- [mapDMTableID],
			P.[LoopRepeatCount],											-- [LoopRepeatCount],
			P.[SegmentRepeatCount],											-- [SegmentRepeatCount],
			P.[IsaRecordID],												-- [IsaRecordID],
			P.[GsRecordID],													-- [GsRecordID],
			P.[StRecordID],													-- [StRecordID],
			10,																-- [ProcessOrder],
			P.[IncludeInFile],												-- [IncludeInFile],
			P.[ArchiveData],												-- [ArchiveData],
			P.[ProductBAFFCode],											-- [ProductBAFFCode],
			P.[OptionBAFFCode],												-- [OptionBAFFCode],
			P.[CoverageLevelBAFFCode],										-- [CoverageLevelBAFFCode],
			P.[AdditionalInformation],										-- [AdditionalInformation],
			P.[ClientProductID],											-- [ClientProductID],
			P.[ClientOptionID],												-- [ClientOptionID],
			P.[ClientCoverageLevelID],										-- [ClientCoverageLevelID],			
			'349',															-- [DTP01_Date_Time_Qualifier],
			'D8',															-- [DTP02_Date_Time_Format_Qual],
			Convert(varchar,dbo.mapGetLastDayOfCurrentMonth (ME.[LocationEffectiveDate]),112)	-- [DTP03_Date_Time_Period]
	FROM 	DataIO834DTP P 
	INNER JOIN	DataIOMember ME 
		ON 	P.[mapJobID] 				= ME.[mapJobID]
		AND	P.[SubscriberID]			= ME.[MemberID]
		AND	P.[mapDirectionFlag]		= ME.[mapDirectionFlag]
	WHERE	P.[mapJobID]				= @intJobID
		AND	P.[IsSubscriber]			= 0
		AND	P.[mapSegmentID]			= 248
		AND	P.[AdditionalInformation]	= 'OriginalDupINS'
		)

	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	


	/*************************************************
		Update REF*1L with old policy # for the terminating Loop
		(Policy Number Changes)
		Subscriber /Dependent
	*************************************************/
	SET @varLogMsg = 'Update REF*1L with old policy #'	

	UPDATE	DO
	SET		DO.[REF02_Reference_Ident]	= ADO.[REF02_Reference_Ident]
	FROM	DataIO834REF DO
	INNER JOIN	ArchiveDataIO834REF ADO
		ON	DO.[mapJobID] 				= ADO.[mapJobID]
		AND	DO.[mapDirectionFlag]		= ADO.[mapDirectionFlag]
		AND	DO.[MemberID] 				= ADO.[MemberID]
		AND	DO.[mapSegmentID]			= ADO.[mapSegmentID]
		AND	DO.[mapDMTableID]			= ADO.[mapDMTableID]
	WHERE	DO.[mapJobID]				= @intJobID
		AND	DO.[AdditionalInformation] 	= 'OriginalDupINS'
		
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


	/*************************************************
		Update DTP356 with the date sent last for the terminating loop
		(Policy Number Changes)
		Subscriber / Dependent
	*************************************************/
	SET @varLogMsg = 'Update DTP356 with the date sent last for the terminating loop'	

	UPDATE	DO
	SET		DO.[DTP03_Date_Time_Period]		= ADO.[DTP03_Date_Time_Period]
	FROM	DataIO834DTP DO
	INNER JOIN ArchiveDataIO834DTP ADO
		ON	DO.[mapJobID] 					= ADO.[mapJobID]
		AND	DO.[mapDirectionFlag]			= ADO.[mapDirectionFlag]
		AND	DO.[MemberID] 					= ADO.[MemberID]
		AND	DO.[mapSegmentID]				= ADO.[mapSegmentID]
	WHERE	DO.[mapJobID]					= @intJobID
		AND	DO.[AdditionalInformation] 		= 'OriginalDupINS'	
		AND	DO.[mapSegmentID] 				= 214
		AND	DO.[DTP01_Date_Time_Qualifier] 	= '356'
	
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
	

	/*************************************************
		Update DTP348 with the date sent last for the terminating loop
		(Policy Number Changes)
		Subscriber / Dependent
	*************************************************/
	SET @varLogMsg = 'Update DTP348 with the date sent last for the terminating loop'	

	UPDATE	DO
	SET		DO.[DTP03_Date_Time_Period]		= ADO.[DTP03_Date_Time_Period]
	FROM	DataIO834DTP DO
	INNER JOIN ArchiveDataIO834DTP ADO
		ON	DO.[mapJobID] 					= ADO.[mapJobID]
		AND	DO.[mapDirectionFlag]			= ADO.[mapDirectionFlag]
		AND	DO.[MemberID] 					= ADO.[MemberID]
		AND	DO.[mapSegmentID]				= ADO.[mapSegmentID]
	WHERE	DO.[mapJobID]					= @intJobID
		AND	DO.[AdditionalInformation] 		= 'OriginalDupINS'	
		AND	DO.[mapSegmentID] 				= 248
		AND	DO.[DTP01_Date_Time_Qualifier] 	= '348'
	
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
	

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END


EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg


/*************************************************************************
	834 Track Changes
*************************************************************************/
SET @varLogMsg = '834 Track Changes'	

EXEC sp_TrackChanges_834_DataIO_Standard	@intClientID, @intJobID, @intJobRunLogID, @intTestMode, @intAuditMode					

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg					


/*************************************************************************
	Post track changes Job Logic 
	(NOT STANDARD 834 Protocol!!!  DO NOT ADD CODE HERE UNLESS WE ARE DOING SPECIAL TC WORK)
*************************************************************************/
/*
SET @varLogMsg = '834 Post Track Changes Job Logic'




IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
*/


/************************
	SE
************************/
SET @varLogMsg = '834 Trailer Records'

EXEC sp_834_DataIO_InsertSE		@intClientID, @intJobID, @intSystemID, @intJobRunLogID, @intTestMode, 
								@varSE02 			= @varStID, 
								@numIsaRecordID		= @numIsaRecordID, 
								@numGsRecordID 		= @numGsRecordID, 
								@numStRecordID 		= @numStRecordID, 
								@numParentRecordID	= @numStRecordID	--@numGsRecordID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END
	

/************************
	GE
************************/
EXEC sp_834_DataIO_InsertGE		@intClientID, @intJobID, @intSystemID, @intJobRunLogID, @intTestMode, 
								@varGE02 			= @varGsID, 
								@numIsaRecordID		= @numIsaRecordID, 
								@numGsRecordID 		= @numGsRecordID, 
								@numParentRecordID	= @numGsRecordID	--@numIsaRecordID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END
	

/************************
	IEA
************************/
EXEC sp_834_DataIO_InsertIEA	@intClientID, @intJobID, @intSystemID, @intJobRunLogID, @intTestMode,
								@varIEA02		= @varIsaID,
								@numIsaRecordID	= @numIsaRecordID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg	


/************************************************
	Update the RecordIDs (ParentRecordID)
************************************************/
SET @varLogMsg = '834 Update Linked RecordIDs'

EXEC sp_834_DataIO_Update_Linked_RecordID	@intClientID, 
											@intJobID, 
											208	-- 8 is the INS Loop
					
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg		


/************************************************
	Update the Count for SE
************************************************/
SET @varLogMsg = '834 Update Count for SE'
					
EXEC sp_834_DataIO_UpdateCountForSE		@intClientID, 
										@intJobID


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg	


RETURN



ERRORHANDLER:
	 --Get the SP Name  
	SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 10 THEN 'Error: There was a problem with ' + @varLogMsg + '.'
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
