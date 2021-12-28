create procedure stage.sp_DataOut_FBO_Holman_C03_ANSI_834_UHC_Medical_2005
			(
			@intEmployersID 	as int, 
			@intJobsID 			as int,
			@intFileLoadLogID	as int,
			@intTestMode		as int,
			@intAuditMode		as int
			)


AS


/******************************************************************
Purpose :   	ANSI 834 Pull for Holman to UHC Medical 
			(BAFF Product 1, Option 11 & 12)

Inputs  :   	EmployersID, JobID
		
Returns :   	None

History:	Nathan Johnson		04/02/2004	Created

		Nathan Johnson		07/06/2004	Modified
		Added code to set DTP*348 to the greater of coveragechangedate 
		or locationchangedate.

		Nathan Johnson		12/1/2004	Modified
		Updated for 2005 Plan Year.

		Nathan Johnson		02/16/2005	Modified
		Changed 1000A NM1 to 'ZZ' per TD #3212.


*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

DECLARE	@numIsaRecordID		numeric
DECLARE	@numGsRecordID		numeric
DECLARE	@numStRecordID		numeric
DECLARE	@num1000C		numeric

DECLARE	@varIsaID		varchar(15)
DECLARE	@varGsID		varchar(15)
DECLARE	@varStID		varchar(15)

DECLARE	@varBGN08		varchar(2)

/*
DECLARE	@intEmployersID 	as int, 
		@intJobsID 			as int,
		@intFileLoadLogID	as int,
		@intTestMode		as int
SELECT	@intEmployersID 	= 24, 
		@intJobsID 			= 357,
		@intFileLoadLogID	= -1,
		@intTestMode		= 1
*/

SET NOCOUNT ON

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
EXEC @numGsRecordID = sp_834_InsertGS	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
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
							@varREF02 = 'HOLMANF', 
							@numIsaRecordID = @numIsaRecordID, 
							@numGsRecordID = @numGsRecordID, 
							@numStRecordID = @numStRecordID, 
							@numParentRecordID = @numStRecordID						

/******************
DTP - File Effective Date
******************/
/*  -- not sent.... 
DECLARE @varCurrentDate datetime
SET @varCurrentDate = CONVERT(varchar, GETDATE(), 112)
EXEC sp_834_InsertDTP_FileEffectiveDate		@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode,
				@varDTP01		= '007',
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
				'Holman', 		--@varN102, 
				'ZZ', 			--@varN103, 
				'210610247', 		--@varN104, 
				@numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID

			
/*******************
1000 B - Payer Name
*******************/
EXEC sp_834_InsertN1_1000B_PayerName	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
				'IN', 			--@varN101, 
				'UNITEDHEALTH GROUP',	--@varN102, 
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

	-- clear out HD06
	update 	DataOut834HD
	set 	HD06_Count = null
	where mapJobsID = @intJobsID


EXEC sp_834_FieldConversion	@intEmployersID, 
				@intJobsID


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
WHERE	BAFFEM.mapJobsID = @intJobsID 
AND 	BAFFEC.ProductsID = '1'
AND 	BAFFEC.OptionsID IN ('11', '12')
AND 	DTP01_Date_Time_Qualifier = '348'
AND 	mapSegmentID = 48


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
					@numParentRecordID = @numGsRecordID

/************************
	GE
************************/
EXEC sp_834_InsertGE	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
					@varGE02 = @varGsID, 
					@numIsaRecordID = @numIsaRecordID, 
					@numGsRecordID = @numGsRecordID, 
					@numParentRecordID = @numIsaRecordID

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
