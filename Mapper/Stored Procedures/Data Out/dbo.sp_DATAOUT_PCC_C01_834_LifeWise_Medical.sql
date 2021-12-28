create procedure stage.sp_DATAOUT_PCC_C01_834_LifeWise_Medical
								(
								@intEmployersID 	as int, 
								@intJobsID 			as int,
								@intFileLoadLogID	as int,
								@intTestMode		as int,
								@intAuditMode		as int
								)


AS


/******************************************************************
Purpose :

Inputs  :   EmployersID, JobID
		
Returns :   None


History:	Nathan Johnson		4/21/2004	Created

		Nathan Johnson		04/30/2004	Modified
		Changed @varIsaID to use sp_834_GetInterchangeCtrlNumber
		
		Richard W Collins	06/23/2004	Modified
		Added code to remove from file any dependents 
		termed per Client Services.
	
		Richard W Collins	07/28/2004	Modified
		Added Update statement to Set BGN element 02 to 
		varISAID

Notes:		

Sample:

DECLARE	@intEmployersID	int
DECLARE	@intJobsID		int

SET @intEmployersID	= 18
SET	@intJobsID = 231

exec 	sp_DATAOUT_PCC_C01_834_LifeWise_Medical @intEmployersID, @intJobsID
*******************************************************************/

DECLARE	@intError			int
DECLARE	@varMessage			varchar(255)
DECLARE	@varSPName			varchar(50)
DECLARE @varCurrentDate			datetime

DECLARE	@numIsaRecordID			numeric
DECLARE	@numGsRecordID			numeric
DECLARE	@numStRecordID			numeric
DECLARE	@num1000C			numeric

DECLARE	@varIsaID			varchar(15)
DECLARE	@varGsID			varchar(15)
DECLARE	@varStID			varchar(15)

DECLARE	@varBGN08			varchar(2)

/*
DECLARE	@intEmployersID 		as int, 
		@intJobsID 		as int,
		@intFileLoadLogID	as int,
		@intTestMode		as int
SELECT	@intEmployersID 		= 10001, 
		@intJobsID 		= 498,
		@intFileLoadLogID	= -1,
		@intTestMode		= 1
*/
SET NOCOUNT ON

-- Set @intFileLoadLogID = -1.... This may need to be changed.... 
SET 	@intFileLoadLogID = -1

--SET	@varIsaID = '000000001'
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
					@varISA05 = 'ZZ', 
					@varISA06 = 'AG037', 
					@varISA07 = 'ZZ', 
					@varISA08 = '00430', 
					@varISA11 = 'U', 
					@varISA12 = '00401', 
					@varISA13 = @varIsaID, 
					@varISA14 = '0', 
					@varISA16 = ':'

/************************
	GS
************************/
EXEC @numGsRecordID = sp_834_InsertGS	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
					@varGS01 = 'BE', 
					@varGS02 = 'AG037', 
					@varGS03 = '00430', 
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
							@varREF02 = '2012177', 
							@numIsaRecordID = @numIsaRecordID, 
							@numGsRecordID = @numGsRecordID, 
							@numStRecordID = @numStRecordID, 
							@numParentRecordID = @numStRecordID						


/******************
	DTP - File Effective Date
******************/
SET @varCurrentDate = CONVERT(varchar, GETDATE(), 112)

EXEC sp_834_InsertDTP_FileEffectiveDate		@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode,
						@varDTP01			= '303',
						-- @varDTP03			= '20000101',
						@varDTP03			= @varCurrentDate,
						@numIsaRecordID 	= @numIsaRecordID, 
						@numGsRecordID 		= @numGsRecordID, 
						@numStRecordID 		= @numStRecordID, 
						@numParentRecordID 	= @numStRecordID

/*******************
	1000 A - Sponsor Name
*******************/
EXEC sp_834_InsertN1_1000A_SponsorName	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
			'P5', 		--@varN101, 
			'PCC', 		--@varN102, 
			'ZZ', 		--@varN103, 
			'931220449', 	--@varN104, 
			@numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID

										
/*******************
	1000 B - Payer Name
*******************/
EXEC sp_834_InsertN1_1000B_PayerName	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
			'IN', 					--@varN101, 
			'LifeWise Health Plan of Oregon',	--@varN102, 
			'FI',					--@varN103, 
			'930931709',				--@varN104, 
			@numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID

/*******************
	1000 C - TPA / Broker Name
*******************/
EXEC @num1000C = sp_834_InsertN1_1000C_TPABrokerName	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
			'TV',					--@varN101, 
			'UNUMPROVIDENT WHEREIWORK',		--@varN102, 
			'FI',					--@varN103, 
			'010278678',				--@varN104, 
			@numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID


/*  Update BGN 02 to FileLoadLogID  */

Update DataOut834BGN
Set BGN02_Reference_Ident = LTrim(RTrim(Cast(@varIsaID as varchar(75))))
Where mapJobsID = @intJobsID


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

---------------------------------------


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
						@varSE02 = @varStID, 
						@numIsaRecordID = @numIsaRecordID, 
						@numGsRecordID = @numGsRecordID, 
						@numStRecordID = @numStRecordID, 
						@numParentRecordID = @numStRecordID--@numGsRecordID


/************************
	GE
************************/
EXEC sp_834_InsertGE	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
						@varGE02 = @varGsID, 
						@numIsaRecordID = @numIsaRecordID, 
						@numGsRecordID = @numGsRecordID, 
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



/*   

	Code to remove from file any termed dependents segments DTP, HD, DMG, NM1, N3, N4, PER
	
	Richard W Collins - 6/23/2004

*/

-- NM1
Update DataOut834NM1
Set IncludeInFile = 122
Where
ParentRecordID in 
(
	Select RecordID From DataOut834INS
	Where
	mapJobsID = 498
	And IsSubscriber = 0
	and ActionFlag = 'T'
)
And mapJobsID = @intJobsID

-- DMG
Update DataOut834DMG
Set IncludeInFile = 122
Where
ParentRecordID in 
(
	Select RecordID From DataOut834INS
	Where
	mapJobsID = 498
	And IsSubscriber = 0
	and ActionFlag = 'T'
)
And mapJobsID = @intJobsID

-- HD
Update DataOut834HD
Set IncludeInFile = 122
Where
ParentRecordID in 
(
	Select RecordID From DataOut834INS
	Where
	mapJobsID = 498
	And IsSubscriber = 0
	and ActionFlag = 'T'
)
And mapJobsID = @intJobsID

-- N3
Update DataOut834N3
Set IncludeInFile = 122
Where
ParentRecordID in 
(
	Select RecordID From DataOut834INS
	Where
	mapJobsID = 498
	And IsSubscriber = 0
	and ActionFlag = 'T'
)
And mapJobsID = @intJobsID

-- N4
Update DataOut834N4
Set IncludeInFile = 122
Where
ParentRecordID in 
(
	Select RecordID From DataOut834INS
	Where
	mapJobsID = 498
	And IsSubscriber = 0
	and ActionFlag = 'T'
)
And mapJobsID = @intJobsID

-- PER
Update DataOut834PER
Set IncludeInFile = 122
Where
ParentRecordID in 
(
	Select RecordID From DataOut834INS
	Where
	mapJobsID = 498
	And IsSubscriber = 0
	and ActionFlag = 'T'
)
And mapJobsID = @intJobsID

-- DTP
Update DataOut834DTP
Set IncludeInFile = 122
Where
ParentRecordID in 
(
	Select RecordID From DataOut834INS
	Where
	mapJobsID = 498
	And IsSubscriber = 0
	and ActionFlag = 'T'
)
And mapJobsID = @intJobsID

-- REF
Update DataOut834REF
Set IncludeInFile = 122
Where
ParentRecordID in 
(
	Select RecordID From DataOut834INS
	Where
	mapJobsID = 498
	And IsSubscriber = 0
	and ActionFlag = 'T'
)
And mapJobsID = @intJobsID
And mapLoopID = 8
And mapSegmentID in (10,11,12)

-- INS
Update DataOut834INS
Set IncludeInFile = 122
Where
RecordID in 
(
	Select RecordID From DataOut834INS
	Where
	mapJobsID = 498
	And IsSubscriber = 0
	and ActionFlag = 'T'
)
And mapJobsID = @intJobsID
and IsSubscriber = 0


/*  	End Code to remove dependents - Richard W Collins  6/23/2004   */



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
