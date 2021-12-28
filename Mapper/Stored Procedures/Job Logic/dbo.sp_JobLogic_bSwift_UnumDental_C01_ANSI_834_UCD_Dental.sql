CREATE PROCEDURE	stage.sp_JobLogic_bSwift_UnumDental_C01_ANSI_834_UCD_Dental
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

Authors	:	Bobby Viall			06/27/2011

History	:	Bobby Viall			09/21/2011
				Removed Pre-TrackChange logic

Notes:		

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
DECLARE @varLogMsg				varchar(500)
DECLARE	@vcRegValue				varchar(255)

/*
	DECLARE	@intClientID		int
	DECLARE	@intJobID			int
	DECLARE	@intJobRunLogID		int
	DECLARE	@intTestMode		int
	DECLARE	@intAuditMode		int
	DECLARE	@intTrackChanges	int

	SET 	@intClientID		= 7008
	SET		@intJobID 			= 1610
	SET		@intJobRunLogID		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET @varStoredProc	= 'sp_JobLogic_bSwift_UnumDental_C01_ANSI_834_UCD_Dental'
	
	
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
												@varISA06 = '010278678', 
												@varISA07 = '33', 
												@varISA08 = '89070', 
												@varISA11 = 'U', 
												@varISA12 = '00401', 
												@varISA13 = @varIsaID, 
												@varISA14 = '0', 
												@varISA16 = ':'


/************************
	GS
************************/
EXEC @numGsRecordID = sp_834_DataIO_InsertGS	@intClientID, @intJobID, @intSystemID, @intJobRunLogID, @intTestMode,
												@varGS01			= 'BE', 
												@varGS02			= '010278678', 
												@varGS03			= '89070SUB', 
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
/*
SET @varLogMsg = '834 Transaction Set Policy'	

EXEC sp_834_DataIO_InsertREF_TransactionSetPolicyNumber		@intClientID, @intJobID, @intSystemID, @intJobRunLogID, @intTestMode, 
															@varREF02			= '000000000000PM056110001', 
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
*/
													
/************************************
	DTP - File Effective Date
************************************/
SET		@varLogMsg = '834 File Effective Date'

DECLARE @varCurrentDate DateTime
SET		@varCurrentDate = CONVERT(varchar, GETDATE(), 112)

EXEC sp_834_DataIO_InsertDTP_FileEffectiveDate		@intClientID, @intJobID, @intSystemID, @intJobRunLogID, @intTestMode,
													@varDTP01			= '007',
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
												'Unum', 			--@varN102, 
												'ZZ', 				--@varN103, 
												'010278678', 		--@varN104, 
												@numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID
	
									
/*************************************
	1000 B - Payer Name
*************************************/
EXEC sp_834_DataIO_InsertN1_1000B_PayerName		@intClientID, @intJobID, @intSystemID, @intJobRunLogID, @intTestMode, 
												'IN', 						--@varN101, 
												'UCCI',						--@varN102, 
												'FI',						--@varN103, 
												'860307623',				--@varN104, 
												@numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID
					

/*************************************
	1000 C - TPA / Broker Name
*************************************/
/*
EXEC @num1000C = sp_834_DataIO_InsertN1_1000C_TPABrokerName		@intClientID, @intJobID, @intSystemID, @intJobRunLogID, @intTestMode, 
																'TV',						--@varN101, 
																'UNUM',						--@varN102, 
																'FI',						--@varN103, 
																'01-0278678',				--@varN104, 
																@numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID
*/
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
/*
SET @varLogMsg = '834 Pre Track Changes Job Logic'

UPDATE	DataIO834REF
SET		REF02_Reference_Ident	= CASE AdditionalInformation	-- DivisionCode
										WHEN '001' THEN '008666640001P002C001'
									END
WHERE	mapJobID				= @intJobID
	AND	mapDirectionFlag		= 0
	AND	REF02_Reference_Ident	= '71790'	-- PlanID

UPDATE	DataIO834REF
SET		REF02_Reference_Ident	= CASE AdditionalInformation	-- DivisionCode
										WHEN '001' THEN '008666640001P001C001'
									END
WHERE	mapJobID				= @intJobID
	AND	mapDirectionFlag		= 0
	AND	REF02_Reference_Ident	= '71791'	-- PlanID

UPDATE	DataIO834REF
SET		REF02_Reference_Ident	= CASE AdditionalInformation	-- DivisionCode
										WHEN '001' THEN '008666660001P001C001'
										WHEN '002' THEN '008666660002P001C001'
									END
WHERE	mapJobID				= @intJobID
	AND	mapDirectionFlag		= 0
	AND	REF02_Reference_Ident	= '71911'	-- PlanID

UPDATE	DataIO834REF
SET		REF02_Reference_Ident	= CASE AdditionalInformation	-- DivisionCode
										WHEN '001' THEN '007355910001P001C001'
									END
WHERE	mapJobID				= @intJobID
	AND	mapDirectionFlag		= 0
	AND	REF02_Reference_Ident	= '72192'	-- PlanID

UPDATE	DataIO834REF
SET		REF02_Reference_Ident	= CASE AdditionalInformation	-- DivisionCode
										WHEN '001' THEN '007355910001P002C001'
									END
WHERE	mapJobID				= @intJobID
	AND	mapDirectionFlag		= 0
	AND	REF02_Reference_Ident	= '72193'	-- PlanID



IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
*/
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
	Select @varSPName = OBJECT_NAME(@@PROCID)
	
	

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