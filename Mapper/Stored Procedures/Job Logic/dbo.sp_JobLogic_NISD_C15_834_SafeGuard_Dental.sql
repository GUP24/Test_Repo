CREATE PROCEDURE stage.sp_JobLogic_NISD_C15_834_SafeGuard_Dental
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

Authors	:	Thuy Bui		06/29/2006

History:	

			Nathan Johnson		09/27/2004	Moved the custom logic to remove certain members from feed to go
											before call to sp_834_Update_Linked_RecordID, so that extra ST loops 
											will only be created when they are needed. 

			Richard W Collins	11/19/2004	Remove Loop 2310 from the file if the Option ID = 6 or 7 per TD #2210

			Richard W Collins	02/18/2005	Loop 1000A, N103 sponsor name changed from FI to ZZ per TD #3234

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 24
SET		@intJobsID 			= 805
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_NISD_C15_834_SafeGuard_Dental]	@intEmployersID, 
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

	SET 	@intEmployersID		= 24
	SET		@intJobsID 			= 805
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/

SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_NISD_C15_834_SafeGuard_Dental'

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
										@varISA06 = '01-0278678', 
										@varISA07 = 'ZZ', 
										@varISA08 = 'SAFEGUARDHEALTH', 
										@varISA11 = 'U', 
										@varISA12 = '00401', 
										@varISA13 = @varIsaID, 
										@varISA14 = '1', 
										@varISA16 = '>'


/************************
	GS
************************/
EXEC @numGsRecordID = sp_834_InsertGS	@intEmployersID, @intJobsID, @intLogLoadID, @intTestMode, 
										@varGS01 = 'BE', 
										@varGS02 = '01-0278678', 
										@varGS03 = 'SAFEGUARDHEALTH', 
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
*/

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 	@varLogMsg							
	

/*******************
	1000 A - Sponsor Name
*******************/
SET @varLogMsg = '834 Loop 1000 Mapping'

EXEC sp_834_InsertN1_1000A_SponsorName	@intEmployersID, @intJobsID, @intLogLoadID, @intTestMode, 
										'P5', 			--@varN101, 
										'NORTHSIDE ISD',	--@varN102, 
										'ZZ', 			--@varN103, 
										'746015904', 		--@varN104, 
										@numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID
	
									
/*******************
	1000 B - Payer Name
*******************/
EXEC sp_834_InsertN1_1000B_PayerName	@intEmployersID, @intJobsID, @intLogLoadID, @intTestMode, 
										'IN', 			--@varN101, 
										'SAFEGUARDHEALTH',	--@varN102, 
										'FI',			--@varN103, 
										'952879515',		--@varN104, 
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

SET @varLogMsg = '834 Pre Track Changes Job Logic'



IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg
*/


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


/* ---- Error Out all records with a coverage end date prior to 1/1/2004 ---- */
UPDATE	DataOut834DTP
SET	IncludeInFile = 13
FROM	DataOut834DTP DTP
WHERE	DTP.mapjobsid = @intJobsID
AND	DTP.DTP01_Date_Time_Qualifier = '349'
AND	DTP.DTP03_Date_Time_Period is not null
AND	Cast(DTP.DTP03_Date_Time_Period as Datetime) < Cast('1/1/2004' as DateTime)


-- Propagate changes to all 834 Tables
EXEC sp_834_ChangeIncludeInFileFlag	@intEmployersID,
									@intJobsID,
									'DataOut834DTP',
									13				

/* ----	Remove all opt-out records from this file ---- */

UPDATE	DataOut834HD
SET		IncludeInFile = 14
FROM	DataOut834HD HD
WHERE	HD05_Coverage_Level_Code = '0'
--	AND 	IsSubScriber = 1
AND		HD.mapJobsID = @intJobsID
AND		HD.mapFileLoadLogID = @intLogLoadID

-- Propagate changes to all 834 Tables
EXEC sp_834_ChangeIncludeInFileFlag	@intEmployersID,
									@intJobsID,
									'DataOut834HD',
									14		


/* 
	Richard W Collins	11/19/2004
	Remove Loop 2310 from the file if the Option ID = 6 or 7  
	Per TD #2210
*/
UPDATE	DataOut834NM1
SET		IncludeInFile = 15
FROM	DataOut834NM1 NM1
WHERE	NM1.[mapJobsID] = @intJobsID
AND		NM1.[OptionBAFFCode] in ('6','7')
AND		NM1.[mapSegmentID] = 53

-- Propagate changes to all 834 Tables
EXEC sp_834_ChangeIncludeInFileFlag	@intEmployersID,
									@intJobsID,
									'DataOut834HD',
									15


UPDATE	DataOut834LX
SET		IncludeInFile = 16
FROM	DataOut834LX LX
WHERE	LX.[mapJobsID] = @intJobsID
AND		LX.[OptionBAFFCode] in ('6','7')
AND		LX.[mapSegmentID] = 52

-- Propagate changes to all 834 Tables
EXEC sp_834_ChangeIncludeInFileFlag	@intEmployersID,
									@intJobsID,
									'DataOut834HD',
									16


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
