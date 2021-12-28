
CREATE PROCEDURE	stage.sp_JobLogic_bSwift_EDI_Test_Client_C01_ANSI_834_BCBS_Medical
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

Authors	:	Bobby Viall			07/01/2011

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

DECLARE @varStoredProc			varchar(200)
DECLARE @varLogMsg				varchar(500)
DECLARE	@vcRegValue				varchar(255)


SET @varStoredProc	= 'sp_JobLogic_bSwift_EDI_Test_Client_C01_ANSI_834_BCBS_Medical'
	
	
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
												@varISA05 = '30', 
												@varISA06 = '01-0278678', 
												@varISA07 = '30', 
												@varISA08 = '382069753', 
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
												@varGS02			= '01-0278678', 
												@varGS03			= '382069753', 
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
															@varREF02			= 'HLT', 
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
												'TEST Services',	--@varN102, 
												'FI', 				--@varN103, 
												'38-3384800', 		--@varN104, 
												@numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID
	
									
/*************************************
	1000 B - Payer Name
*************************************/
EXEC sp_834_DataIO_InsertN1_1000B_PayerName		@intClientID, @intJobID, @intSystemID, @intJobRunLogID, @intTestMode, 
												'IN', 						--@varN101, 
												'BCBS MI(NASCO)',			--@varN102, 
												'FI',						--@varN103, 
												'382069753',				--@varN104, 
												@numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID
					

/*************************************
	1000 C - TPA / Broker Name
*************************************/
EXEC @num1000C = sp_834_DataIO_InsertN1_1000C_TPABrokerName		@intClientID, @intJobID, @intSystemID, @intJobRunLogID, @intTestMode, 
																'TV',						--@varN101, 
																'UNUM',						--@varN102, 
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

	/**********************************************************************************************
 		Loop 2000 - Member Policy Number
 		Set REF02 based on MC.PlanID, ME.State, and the existence of ME.RelationCode = 8
	**********************************************************************************************/
	SET @varLogMsg = 'Set REF02 based on MC.PlanID, ME.State, and the existence of ME.RelationCode = 8' 

	UPDATE	REF
	SET		REF.REF02_Reference_Ident	= 'yes'
	FROM	DataIO834REF REF
	INNER JOIN	DataIOMember ME
		ON	ME.MemberID					= REF.MemberID
		AND	ME.mapJobID					= REF.mapJobID
		AND	ME.mapDirectionFlag			= REF.mapDirectionFlag
		AND	ME.RelationCode				= '1'
	INNER JOIN	DataIOMember DE
		ON	ME.MemberID					= DE.SubscriberID
		AND	ME.mapJobID					= DE.mapJobID
		AND	ME.mapDirectionFlag			= DE.mapDirectionFlag
		AND	DE.RelationCode				= '8'
	WHERE	REF.mapJobID				= @intJobID
		AND REF.mapSegmentID			= 211
		AND	REF.mapDirectionFlag		= 0 

	UPDATE	DREF
	SET		DREF.REF02_Reference_Ident	= 'yes'
	FROM	DataIO834REF DREF
	INNER JOIN	DataIO834REF MREF
		ON	MREF.SubscriberID			= DREF.SubscriberID
		AND	MREF.mapJobID				= DREF.mapJobID
		AND	MREF.mapDirectionFlag		= DREF.mapDirectionFlag
		AND	MREF.REF02_Reference_Ident	= 'yes'
	WHERE	DREF.mapJobID				= @intJobID
		AND DREF.mapSegmentID			= 211
		AND	DREF.mapDirectionFlag		= 0

	UPDATE	REF
	SET		REF.REF02_Reference_Ident	=	CASE REF.[OptionBAFFCode]
												WHEN 70340 THEN	CASE
																	WHEN REF.[REF02_Reference_Ident] = 'yes' THEN	CASE
																														WHEN REF.[AdditionalInformation] = 'GA' THEN '75433 2008'
																														WHEN REF.[AdditionalInformation] != 'GA' THEN '75433 2004'
																													END
																	WHEN REF.[REF02_Reference_Ident] != 'yes' THEN	CASE
																														WHEN REF.[AdditionalInformation] = 'GA' THEN '75433 2006'
																														WHEN REF.[AdditionalInformation] != 'GA' THEN '75433 2000'
																													END
																END
												WHEN 70341 THEN	CASE
																	WHEN REF.[REF02_Reference_Ident] = 'yes' THEN	CASE
																														WHEN REF.[AdditionalInformation] = 'GA' THEN '75433 4108'
																														WHEN REF.[AdditionalInformation] != 'GA' THEN '75433 4006'
																													END
																	WHEN REF.[REF02_Reference_Ident] != 'yes' THEN	CASE
																														WHEN REF.[AdditionalInformation] = 'GA' THEN '75433 4106'
																														WHEN REF.[AdditionalInformation] != 'GA' THEN '75433 4000'
																													END
																END
											END
	FROM	DataIO834REF REF
	WHERE	REF.mapJobID				= @intJobID
		AND REF.mapSegmentID			= 211
		AND	REF.mapDirectionFlag		= 0
	
	
	
		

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
	--Get the SP Name from the SysObjects Table
	SELECT	@varSPName = Name
	FROM	SysObjects
	WHERE	ID = @@PROCID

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

GO


EXEC	dba.StageToDBO

GO
