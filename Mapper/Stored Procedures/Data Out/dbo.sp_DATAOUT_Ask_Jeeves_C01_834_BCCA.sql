create procedure stage.sp_DATAOUT_Ask_Jeeves_C01_834_BCCA
		(
		@intEmployersID 	as int, 
		@intJobsID 		as int,
		@intFileLoadLogID	as int,
		@intTestMode		as int,
		@intAuditMode		as int
		)


AS


/******************************************************************
Purpose : This Proc will do an Ask Jeeves C01 834 BCCA Outbound

Inputs  : EmployersID
	  JobID
		
Returns : None

Authors	: Richard W Collins	04/23/2004

History : Richard W Collins	04/23/2004	Created
	  Richard W Collins     04/26/2004      Modified - Remove dashes from REF02 SSN #
	  
	  Jason V Carden		06/02/2005		Modified (TD# 4100)
	  										1) 1000A, N103, Changed from FI to ZZ
											2) 1000A, N104, Removed dash from value
	  Jason V Carden		11/08/2005		Modified (TD# 399)
	  										1) 1000C, N103, Changed from FI to 94
										
	
Notes:		

Sample:

DECLARE	@intEmployersID	int
DECLARE	@intJobsID		int

SET @intEmployersID	= 18
SET	@intJobsID = 231

exec 	sp_DATAOUT_Ask_Jeeves_C01_834_BCCA @intEmployersID, @intJobsID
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
DECLARE @varCurrentDate				datetime
DECLARE	@varBGN08				varchar(2)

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

SET	@varIsaID = '000000001'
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
			@varISA08 = 'BCC4010BE', 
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
			@varGS03 = 'BCC4010BE', 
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
			@varREF02 = 'C21991', 
			@numIsaRecordID = @numIsaRecordID, 
			@numGsRecordID = @numGsRecordID, 
			@numStRecordID = @numStRecordID, 
			@numParentRecordID = @numStRecordID						


/******************
	DTP - File Effective Date
******************/
SET @varCurrentDate = CONVERT(varchar, GETDATE(), 112)

EXEC sp_834_InsertDTP_FileEffectiveDate		@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode,
			@varDTP01			= '007',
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
			'P5', 	--@varN101, 
			'ASK JEEVES', --@varN102, 
			'ZZ', 	--@varN103, 
			'943334199', --@varN104, 
			@numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID

										
/*******************
	1000 B - Payer Name
*******************/
EXEC sp_834_InsertN1_1000B_PayerName	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
			'IN', 			--@varN101, 
			'WellPoint company',		--@varN102, 
			'FI',			--@varN103, 
			'953760001',	--@varN104, 
			@numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID

/*******************
	1000 C - TPA / Broker Name
*******************/
EXEC @num1000C = sp_834_InsertN1_1000C_TPABrokerName	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
			'TV',					--@varN101, 
			'UNUMPROVIDENT CAMPUS',	--@varN102, 
			'94',					--@varN103, 
			'01',			--@varN104, 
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

/****************************************************************************************

   Custom code Start 4/26/04 - Richard W Collins

****************************************************************************************/

-- Code for Option 3
-- Employees
UPDATE DO
SET REF02_Reference_Ident = 	CASE 	WHEN EM.State IN ('GA', 'HI','NJ','TX','NC','OK')
						THEN '1333JS' 
					WHEN EM.State IN ('MA','AR')
						THEN '1333JU' 
					ELSE '1333JQ' 
				END

FROM DataOut834REF DO
JOIN DataOutSingleBAFFEmployees EM on EM.MapperID = DO.Mapperid 
WHERE DO.mapJobsID = @intJobsID
AND mapLoopID = 17
AND mapSegmentID = 50
AND REF02_Reference_Ident = '3'

-- Dependents
UPDATE DO
SET REF02_Reference_Ident = 	CASE 	WHEN DE.State IN ('GA', 'HI','NJ','TX','NC','OK')
						THEN '1333JS' 
					WHEN DE.State IN ('MA','AR')
						THEN '1333JU' 
					ELSE '1333JQ' 
				END

FROM DataOut834REF DO
JOIN DataOutSingleBAFFDependents DE on DE.MapperID = DO.Mapperid 
WHERE DO.mapJobsID = @intJobsID
AND mapLoopID = 17
AND mapSegmentID = 50
AND REF02_Reference_Ident = '3'



-- Remove dashes from SSN # on REF02, Loop 2000 (Member level detail, Member Number)
EXEC sp_br_ReplaceField @intEmployersID, @intJobsID, 'DataOut834REF', 'REF02_Reference_Ident', '-', ''

/****************************************************************************************

   Custom code End 4/26/04 - Richard W Collins

****************************************************************************************/




--Track Changes
EXEC sp_TrackChanges_834_Standard	@intEmployersID, 
				@intJobsID,
				@intTestMode,
				@intFileLoadLogID,
				@intAuditMode
	
/* 

   Custom code Start 6/15/04 - Richard W Collins  
   Set IncludeInFile Flag to 199 on DataOut834DTP
   for all 348 and 349 DTP03_Date_Time_Period = 7/1/2004
   mapSegmentID = 48, mapLoopID = 17

*/ 						
/*  Waiting on Client Services for answer to determine whether or not 
   to test/enable this code
Update DataOut834DTP
Set IncludeInFile = 199
Where mapJobsID = @intJobsID
And   mapSegmentID = 48
And   mapLoopID = 17
And   AdditionalInformation = '348'
And   Cast(DTP03_Date_Time_Period as Datetime) = cast('7/1/2004' as DateTime)
And   PersonsID in
(
  Select PersonsID From DataOut834DTP 
  Where Cast(DTP03_Date_Time_Period as Datetime) = cast('7/1/2004' as DateTime)
--  And  mapJobsID = @intJobsID
  And   mapJobsID = 503
  And   mapSegmentID = 48
  And   mapLoopID = 17 
  And   AdditionalInformation = '349'
)

*/
/* 

  End Custom Code 6/15/2004

*/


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
