CREATE PROCEDURE [Stage].[sp_JobLogic_FBO_Holman_C03_ANSI_834_UHC_Medical]
        (  
        @intEmployersID  as int,   
        @intJobsID    as int,  
        @intLogLoadID  as int,  
        @intTestMode  as int,  
        @intAuditMode  as int,  
        @intTrackChanges  as int  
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

Authors	:	Gopala				07/26/2006

History:	Bobby Viall			11/21/2008
				TD#3224			Added Loop 2300 for Dental
				
			Richard W Collins	07/14/2009
				TD#3452			Modified coding for Dental move to Product 87 from 2 and options 1,2 from 16,17

			Richard W Collins	07/22/2009
				TD#3452			Revision II - added further logic to enforce DTP 348 min date registry key

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 50
SET		@intJobsID 			= 602
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_FBO_Holman_C03_ANSI_834_UHC_Medical]	@intEmployersID, 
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

	SET 	@intEmployersID		= 50
	SET		@intJobsID 			= 602
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_FBO_Holman_C03_ANSI_834_UHC_Medical'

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
				@varISA07 = '30', 
				@varISA08 = '411289245', 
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
				@varGS02 = '01-0278678', 
				@varGS03 = 'CES', 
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
EXEC sp_834_InsertBGN	@intEmployersID, @intJobsID, @intLogLoadID, @intTestMode, 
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
	BGN
*********************/
SET @varLogMsg = '834 Transaction Set Policy'	

EXEC sp_834_InsertREF_TransactionSetPolicyNumber	@intEmployersID, @intJobsID, 
							@intLogLoadID, @intTestMode, 
							@varREF02 = 'HOLMANF', 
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
/*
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
				'Holman', 		--@varN102, 
				'ZZ', 			--@varN103, 
				'210610247', 		--@varN104, 
				@numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID
					
	
									
/*******************
	1000 B - Payer Name
*******************/
EXEC sp_834_InsertN1_1000B_PayerName	@intEmployersID, @intJobsID, @intLogLoadID, @intTestMode, 
				'IN', 			--@varN101, 
				'UNITEDHEALTH GROUP',	--@varN102, 
				'FI',			--@varN103, 
				'411289245',		--@varN104, 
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

	-- clear out HD06
	update 	DataOut834HD
	set 	HD06_Count = null
	where mapJobsID = @intJobsID


SET @varLogMsg = '834 Pre Track Changes Job Logic'

-- If subscriber changes Loop 2000 Member Policy Number REF02 due to a location change, 
-- then the Loop 2300 Health Coverage Date DTP 348 should be the coveragechangedate or locationchangedate,
-- whichever is greater. 
-- (NOTE: If there was a DTP348MinDate key for this job, it would have already been set 
--        in the previous step by sp_834_FieldConversion.  If this date is later than
--        coveragechangedate or locationchangedate, the DTP348MinDate will be used.     )

UPDATE 	DO
SET  DTP03_Date_Time_Period = CONVERT(VARCHAR, dbo.mapMax3Date(CAST(BAFFEC.CoverageChangeDate AS DATETIME), 
				CAST(BAFFEM.LocationChangeDate AS DATETIME),
				CAST(Do.DTP03_Date_Time_Period AS DATETIME)), 112)
FROM	DataOutSingleBAFFEmployees BAFFEM
	INNER JOIN DataOutSingleBAFFEmployeeCoverage BAFFEC	
		ON BAFFEM.mapJobsID = BAFFEC.mapJobsID
		AND BAFFEM.MapperID = BAFFEC.MapperID
	INNER JOIN DataOut834DTP DO
		ON DO.mapJobsID = BAFFEM.mapJobsID
		AND DO.SubscriberMapperID = BAFFEM.MapperID
		--TD#3452 - Added join to tighten between products
		AND DO.ProductBAFFCode = BAFFEC.ProductsID
WHERE	BAFFEM.mapJobsID = @intJobsID 
	AND 	BAFFEC.ProductsID = '1'
	--TD#3452 - Added options 13-18
	AND 	BAFFEC.OptionsID IN ('11', '12', '13', '14', '15', '16', '17', '18')
	AND 	DTP01_Date_Time_Qualifier = '348'
	AND 	mapSegmentID = 48


--	TD#3224	- Dental Loop
UPDATE 	DO
SET  DTP03_Date_Time_Period = CONVERT(VARCHAR, dbo.mapMax3Date(
								CAST(BAFFEC.CoverageChangeDate AS DATETIME), 
								CAST(BAFFEM.LocationChangeDate AS DATETIME),
								CAST(Do.DTP03_Date_Time_Period AS DATETIME)), 112)
FROM	DataOutSingleBAFFEmployees BAFFEM
INNER JOIN DataOutSingleBAFFEmployeeCoverage BAFFEC	
	ON	BAFFEM.mapJobsID		= BAFFEC.mapJobsID
	AND BAFFEM.MapperID			= BAFFEC.MapperID
INNER JOIN DataOut834DTP DO
	ON	DO.mapJobsID			= BAFFEM.mapJobsID
	AND DO.SubscriberMapperID	= BAFFEM.MapperID
	--TD#3452 - Added join to tighten between products
	AND DO.ProductBAFFCode 		= BAFFEC.ProductsID
WHERE	BAFFEM.mapJobsID = @intJobsID 
	--TD#3452 - Changed product from 2 to 87 and options 16,17 to 1,2
	AND BAFFEC.ProductsID			= '87'
	AND BAFFEC.OptionsID			IN ('1','2')
	AND DTP01_Date_Time_Qualifier	= '348'
	AND mapSegmentID = 48



IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

-- Ensure Min date for DTP348 is enforced
DECLARE @DTPMinDate VARCHAR(20)

EXEC sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'DTP348MinDate', @DTPMinDate OUTPUT

IF ISDATE(ISNULL(@DTPMinDate, '')) = 1
BEGIN
	
	UPDATE  DO
	SET	DTP03_Date_Time_Period = CONVERT(VARCHAR, 
						 (dbo.mapMaxDate(CAST(@DTPMinDate AS DATETIME), CAST(DTP03_Date_Time_Period AS DATETIME))), 
						 112)
	FROM DataOut834DTP DO
	WHERE mapJobsID = @intJobsID
	AND DTP03_Date_Time_Period IS NOT NULL
	AND DTP01_Date_Time_Qualifier = '348'

END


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



RETURN


ERRORHANDLER:
	--Get the SP Name
	Select @varSPName = OBJECT_NAME(@@PROCID)
	
	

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