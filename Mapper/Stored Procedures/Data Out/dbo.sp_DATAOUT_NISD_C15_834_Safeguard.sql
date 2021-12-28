create procedure stage.sp_DATAOUT_NISD_C15_834_Safeguard
				(
				@intEmployersID 	as int, 
				@intJobsID 			as int,
				@intFileLoadLogID	as int,
				@intTestMode		as int,
				@intAuditMode		as int
				)


AS


/******************************************************************
Purpose :   	This Proc will pull a carrier feed for NISD - Safeguard Dental

Inputs  :   	EmployersID,
		JobID,
		LoadLogID	
		TestModeFlag,
		AuditModeFlag
		
Returns :   	None


History	:   	Richard W Collins	09/3/2004	Created

		Nathan Johnson		09/27/2004	Modified
		Moved the custom logic to remove certain members from feed to go
		before call to sp_834_Update_Linked_RecordID, so that extra ST loops 
		will only be created when they are needed. 

		Richard W Collins	11/19/2004	Modified
		Remove Loop 2310 from the file if the Option ID = 6 or 7 per TD #2210
		
		Richard W Collins	02/18/2005	Modified
		Loop 1000A, N103 sponsor name changed from FI to ZZ per TD #3234

Notes:		

Sample:

DECLARE	@intEmployersID	int
DECLARE	@intJobsID	int

SET 	@intEmployersID	= 24
SET	@intJobsID 	= 526

exec 	sp_Dataout_NISD_C15_834_Safeguard @intEmployersID, @intJobsID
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

/*
DECLARE	@intEmployersID 		as int, 
		@intJobsID 		as int,
		@intFileLoadLogID	as int,
		@intTestMode		as int
SELECT	@intEmployersID 		= 24, 
		@intJobsID 		= 526,
		@intFileLoadLogID	= -1,
		@intTestMode		= 1
*/

SET NOCOUNT ON

EXEC sp_834_GetInterchangeCtrlNumber 	@intEmployersID, 
					@intJobsID, 
					@varIsaID OUTPUT       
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
		

/*************************************************************************
CLEAR MAP ERROR'S TABLE and other DataOut Tables
*************************************************************************/
EXEC sp_br_DeleteTablesForJob	@intEmployersID, 
								@intJobsID


/*******************************
		ISA
*******************************/
EXEC @numIsaRecordID = sp_834_InsertISA	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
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
EXEC @numGsRecordID = sp_834_InsertGS	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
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
EXEC @numStRecordID = sp_834_InsertST	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
					@varST02 = @varStID, 
					@numIsaRecordID = @numIsaRecordID, 
					@numGsRecordID = @numGsRecordID, 
					@numParentRecordID = @numGsRecordID

/*********************
	BGN
*********************/
EXEC sp_834_InsertBGN	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
			@varBGN01 = '00', 
			@varBGN08 = @varBGN08, 
			@intSendTimeCode = 1, 
			@numIsaRecordID = @numIsaRecordID, 
			@numGsRecordID = @numGsRecordID, 
			@numStRecordID = @numStRecordID, 
			@numParentRecordID = @numStRecordID




/*********************
	BGN
*********************/
/*
EXEC sp_834_InsertREF_TransactionSetPolicyNumber	@intEmployersID, @intJobsID, 
							@intFileLoadLogID, @intTestMode, 
							@varREF02 = '0718535', 
							@numIsaRecordID = @numIsaRecordID, 
							@numGsRecordID = @numGsRecordID, 
							@numStRecordID = @numStRecordID, 
							@numParentRecordID = @numStRecordID						

*/

/******************
	DTP - File Effective Date
******************/
DECLARE @varCurrentDate DateTime
SET @varCurrentDate = CONVERT(varchar, GETDATE(), 112)
/*
EXEC sp_834_InsertDTP_FileEffectiveDate		@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode,
						@varDTP01		= '007',
						-- @varDTP03		= '20000101',
						@varDTP03		= @varCurrentDate,
						@numIsaRecordID 	= @numIsaRecordID, 
						@numGsRecordID 		= @numGsRecordID, 
						@numStRecordID 		= @numStRecordID, 
						@numParentRecordID 	= @numStRecordID
*/

/*******************
	1000 A - Sponsor Name
*******************/
EXEC sp_834_InsertN1_1000A_SponsorName	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
					'P5', 			--@varN101, 
					'NORTHSIDE ISD',	--@varN102, 
					'ZZ', 			--@varN103, 
					'746015904', 		--@varN104, 
					@numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID

										
/*******************
	1000 B - Payer Name
*******************/
EXEC sp_834_InsertN1_1000B_PayerName	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
					'IN', 			--@varN101, 
					'SAFEGUARDHEALTH',	--@varN102, 
					'FI',			--@varN103, 
					'952879515',		--@varN104, 
					@numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID

/*******************
	1000 C - TPA / Broker Name
*******************/
EXEC @num1000C = sp_834_InsertN1_1000C_TPABrokerName	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
					'TV',			--@varN101, 
					'UnumProvident Campus',	--@varN102, 
					'FI',			--@varN103, 
					'010278678',		--@varN104, 
					@numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID


/************************************************
	***************************************
		Insert the Dynamic Mapping Group 1
	***************************************
************************************************/
EXEC sp_br_DynamicMapping	@intEmployersID, 
				@intJobsID, 
				@intFileLoadLogID, 
				1


--Conversions
EXEC sp_834_Conversion		@intJobsID

EXEC sp_834_FieldConversion	@intEmployersID, 
				@intJobsID


--Track Changes
EXEC sp_TrackChanges_834_Standard	@intEmployersID, 
					@intJobsID,
					@intTestMode,
					@intFileLoadLogID,
					@intAuditMode
							

/************************
	SE
************************/
EXEC sp_834_InsertSE	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
			@varSE02 	= @varStID, 
			@numIsaRecordID = @numIsaRecordID, 
			@numGsRecordID 	= @numGsRecordID, 
			@numStRecordID 	= @numStRecordID, 
			@numParentRecordID = @numStRecordID--@numGsRecordID


/************************
	GE
************************/
EXEC sp_834_InsertGE	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
			@varGE02 	= @varGsID, 
			@numIsaRecordID = @numIsaRecordID, 
			@numGsRecordID 	= @numGsRecordID, 
			@numParentRecordID = @numGsRecordID--@numIsaRecordID


/************************
	IEA
************************/
EXEC sp_834_InsertIEA	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode,
			@varIEA02 = @varIsaID,
			@numIsaRecordID = @numIsaRecordID




	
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
	SET	IncludeInFile = 14
	FROM	DataOut834HD HD
	WHERE	HD05_Coverage_Level_Code = '0'
--	AND 	IsSubScriber = 1
	AND	HD.mapJobsID = @intJobsID
	AND	HD.mapFileLoadLogID = @intFileLoadLogID
	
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
	SET	IncludeInFile = 15
	FROM	DataOut834NM1 NM1
	WHERE	NM1.[mapJobsID] = @intJobsID
	AND	NM1.[OptionBAFFCode] in ('6','7')
	AND	NM1.[mapSegmentID] = 53

	-- Propagate changes to all 834 Tables
	EXEC sp_834_ChangeIncludeInFileFlag	@intEmployersID,
						@intJobsID,
						'DataOut834HD',
						15
			
	UPDATE	DataOut834LX
	SET	IncludeInFile = 16
	FROM	DataOut834LX LX
	WHERE	LX.[mapJobsID] = @intJobsID
	AND	LX.[OptionBAFFCode] in ('6','7')
	AND	LX.[mapSegmentID] = 52
	
	-- Propagate changes to all 834 Tables
	EXEC sp_834_ChangeIncludeInFileFlag	@intEmployersID,
						@intJobsID,
						'DataOut834HD',
						16




/************************
Update the RecordID's (ParentRecordID)
************************/
EXEC sp_834_Update_Linked_RecordID	@intEmployersID, 
					@intJobsID, 
					8 --8 is the INS Loop

EXEC sp_834_UpdateCountForSE		@intEmployersID, 
					@intJobsID
								

--Archive the data in the Tables
EXEC sp_br_Archive834DataOut		@intJobsID,
					@intTestMode


IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem Truncating the BAFF Tables'
			WHEN 2 THEN 'Invalid NULL for AuditMode'
			WHEN 3 THEN 'Error getting the Log Log ID'
			WHEN 4 THEN 'Error Deleting the Error Table'
			WHEN 5 THEN 'Error getting the Linked Server Information'
			WHEN 6 THEN 'Error getting the Campus Config Table and Campus EmployersID'
			WHEN 7 THEN 'Error getting the BAFF 4.0 Standard Campus Tables'
			WHEN 8 THEN 'Error getting the DataOut BAFF 4.0 Standard data'
			WHEN 9 THEN 'Error performing the BAFF 4.0 Standard Conversions'
			WHEN 10 THEN 'Error performing the Track Changes'
			WHEN 11 THEN 'Error updating the Trailer Record'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
