create procedure stage.sp_DATAOUT_Euro_C10_834_UHC_Medical
				(
				@intEmployersID 	as int, 
				@intJobsID 			as int,
				@intFileLoadLogID	as int,
				@intTestMode		as int,
				@intAuditMode		as int
				)


AS


/******************************************************************
Purpose :   	This Proc will do ANSI 834 pull for Euro to UHC

Inputs  :   	EmployersID,
		JobID,
		LoadLogID	
		TestModeFlag,
		AuditModeFlag
		
Returns :   	None


History	:   Richard W Collins		12/27/2004	Created

			Richard W Collins		01/05/2005	Modified
			Updated BG02 to "EURO RSCG" instead of mapFileLoadLogID per TD #2819

			Richard W Collins		01/20/2005	Modified
			Added Master Transaction Set Policy # per TD #2819

			Nathan Johnson			01/25/2005	Modified
			Changed Transaction Set Policy # per TD #2981.
		
			Richard W Collins		02/16/2005	Modified
			Changed Loop 1000A, N103 from FI to ZZ per TD #3208
			
			Richard W Collins		12/19/2005	Modified per TD #658 (BAEDI)
			Added code to set Where Clause 299/300 or 404/405 for 2005/2006 Where conditions based on OE_Flag = 2005 or 2006
			
		
		
Notes:		

Sample:

DECLARE		@intEmployersID		int
DECLARE		@intJobsID		int

SET 		@intEmployersID		= 45
SET		@intJobsID 		= 620

exec 		sp_DATAOUT_Euro_C10_834_UHC_Medical	 @intEmployersID, @intJobsID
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

DECLARE @varOEFlag				varchar(10)

exec	sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'OE_Flag', @varOEFlag OUTPUT

IF (@varOEFlag = '2005')
	BEGIN
		UPDATE 	mjDM
		SET		mapDMWhereClauseID = 299
		FROM	mapDMTableClause	 mjDM
		WHERE	mapJobsID = 620
		AND		mapDMWHEREClauseID = 404
		
		UPDATE 	mjDM
		SET		mapDMWhereClauseID = 300
		FROM	mapDMTableClause	 mjDM
		WHERE	mapJobsID = 620
		AND		mapDMWHEREClauseID = 405
	END

IF (@varOEFlag = '2006')
	BEGIN
		UPDATE 	mjDM
		SET		mapDMWhereClauseID = 404
		FROM	mapDMTableClause	 mjDM
		WHERE	mapJobsID = 620
		AND		mapDMWHEREClauseID = 299
		
		UPDATE 	mjDM
		SET		mapDMWhereClauseID = 405
		FROM	mapDMTableClause	 mjDM
		WHERE	mapJobsID = 620
		AND		mapDMWHEREClauseID = 300
	END	

/*
DECLARE		@intEmployersID 	as int, 
		@intJobsID 		as int,
		@intFileLoadLogID	as int,
		@intTestMode		as int
SELECT		@intEmployersID 	= 45, 
		@intJobsID 		= 620,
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
					@varISA06 = '131898173', 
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
EXEC @numGsRecordID = sp_834_InsertGS	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
					@varGS01 = 'BE', 
					@varGS02 = 'EURO RSCG', 
					@varGS03 = 'CES', 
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

EXEC sp_834_InsertREF_TransactionSetPolicyNumber	@intEmployersID, @intJobsID, 
							@intFileLoadLogID, @intTestMode, 
							@varREF02 = 'EURORSCF', 
							@numIsaRecordID = @numIsaRecordID, 
							@numGsRecordID = @numGsRecordID, 
							@numStRecordID = @numStRecordID, 
							@numParentRecordID = @numStRecordID						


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
					'EURO RSCG WORLDWIDE',	--@varN102, 
					'ZZ', 			--@varN103, 
					'132590823', 		--@varN104, 
					@numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID

										
/*******************
	1000 B - Payer Name
*******************/
EXEC sp_834_InsertN1_1000B_PayerName	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
					'IN', 			--@varN101, 
					'UnitedHealth Group',	--@varN102, 
					'FI',			--@varN103, 
					'411289245',		--@varN104, 
					@numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID

/*******************
	1000 C - TPA / Broker Name
*******************/
EXEC @num1000C = sp_834_InsertN1_1000C_TPABrokerName	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
					'TV',			--@varN101, 
					'UnumProvident Campus',	--@varN102, 
					'FI',			--@varN103, 
					'131898173',		--@varN104, 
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

/*

	Richard W Collins	1/5/2005
	Update BGN02 to "EURO RSCG" per TD #2819

*/

UPDATE	DataOut834BGN
SET	BGN02_Reference_Ident = 'EURO RSCG'
FROM	DataOut834BGN
WHERE	mapJobsID = @intJobsID

/*
	Richard W Collins	
	Update HD05 CoverageLevel to ESP for all records with E1D and the 
	dependent relation = '2' (Stored in HD06_Count from Dynamic mapping)
*/

UPDATE	DataOut834HD
SET	HD05_Coverage_Level_Code = 'ESP'
FROM	DataOut834HD
Where 	mapJobsID = @intJobsID
AND 	HD05_Coverage_Level_Code = 'E1D'
AND 	SubscriberMapperID In
	(
		SELECT 	SubscriberMapperID
		FROM	DataOut834HD
		WHERE	mapJobsID = @intJobsID
		AND	IsSubscriber = 0
		AND	HD06_Count = '2'
	)


-- Clear out temporary data from HD06_Count
UPDATE	DataOut834HD
SET	HD06_Count = NULL
FROM	DataOut834HD
Where 	mapJobsID = @intJobsID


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
