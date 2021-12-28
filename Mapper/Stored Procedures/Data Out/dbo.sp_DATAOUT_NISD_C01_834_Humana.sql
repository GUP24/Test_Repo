create procedure stage.sp_DATAOUT_NISD_C01_834_Humana
		(
		@intEmployersID 	as int, 
		@intJobsID 		as int,
		@intFileLoadLogID	as int,
		@intTestMode		as int,
		@intAuditMode		as int
		)


AS


/******************************************************************
Purpose : 	This Proc will do a NISD C01 Pull

Inputs  :  	EmployersID, JobID, FileLoadLogID, TestMode 
		
Returns :  	None

Authors	:  	Richard W Collins	05/3/2004

History :  	Richard W Collins	05/3/2004	Created

		Nathan Johnson		07/06/2004	Modified	
		Removed the call to sp_834_InsertREF_TransactionSetPolicyNumber.

		Richard W Collins	08/09/2004	Modified
		Added logic to set Student status code = 'F' for all
		non-spouse dependents between the ages of 19-25 inclusive.
		
		Nathan Johnson		8/31/2004	Modified
		Added logic to add extra BGN, 1000A, 1000B, and 1000C segments
		if there are more than one ST loop in the file.
		
		Nathan Johnson		09/29/2004	Modified
		Removed code added on 8/31/204 because this is now being done 
		in sp_834_Update_Linked_RecordID (TD #1439).
			
Notes:		

DECLARE	@intEmployersID	int
DECLARE	@intJobsID		int

SET @intEmployersID	= 24
SET @intJobsID	 	= 507

exec 	sp_DataOut_NISD_C01_834_Humana @intEmployersID, @intJobsID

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


--SET	@varIsaID = '000000001'

/* 					       */
/* new code to generate unique ISAID # for 834 */
/* 					       */
EXEC sp_834_GetInterchangeCtrlNumber 	@intEmployersID, 
					@intJobsID, 
					@varIsaID OUTPUT       
SET 	@varIsaID = '1' + RIGHT(@varIsaID, 8)			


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
		@varISA05 = '01', 
		@varISA06 = '072856946', 
		@varISA07 = '01', 
		@varISA08 = '049944143', 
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
		@varGS02 = '072856946', 
		@varGS03 = '049944143', 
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
	REF - Transaction Set Policy Number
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
SET @varCurrentDate = CONVERT(varchar, GETDATE(), 112)

/*
EXEC sp_834_InsertDTP_FileEffectiveDate		@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode,
		@varDTP01			= '007',
		-- @varDTP03			= '20000101',
		@varDTP03			= @varCurrentDate,
		@numIsaRecordID 	= @numIsaRecordID, 
		@numGsRecordID 		= @numGsRecordID, 
		@numStRecordID 		= @numStRecordID, 
		@numParentRecordID 	= @numStRecordID
*/

/*******************
	1000 A - Sponsor Name
*******************/
EXEC sp_834_InsertN1_1000A_SponsorName	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
		'P5', 	--@varN101, 
		'NISD', --@varN102, 
		'FI', 	--@varN103, 
		'74-6015904', --@varN104, 
		@numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID

										
/*******************
	1000 B - Payer Name
*******************/
EXEC sp_834_InsertN1_1000B_PayerName	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
		'IN', 			--@varN101, 
		'Humana',		--@varN102, 
		'FI',			--@varN103, 
		'610647538',	--@varN104, 
		@numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID

/*******************
	1000 C - TPA / Broker Name
*******************/
EXEC @num1000C = sp_834_InsertN1_1000C_TPABrokerName	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
		'TV',					--@varN101, 
		'UNUMPROVIDENT CAMPUS',	--@varN102, 
		'FI',					--@varN103, 
		'01-0278678',			--@varN104, 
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

	Richard W Collins	08/09/2004
	Update Student Status code = 'F' for INS09 for
	non-spouse dependents.

*/

UPDATE		DataOut834INS
SET		INS09_Student_Status_Code = 'F'
FROM 		DataOut834INS DO 
INNER JOIN	DataOutSingleBAFFDependents DB On DO.DependentsMapperID = DB.DependentsMapperID
WHERE 		DependentRelationID not in (2,28)
And 		DateDiff(YY,Cast(DB.DateOfBirth as DateTime),getdate()) <= 25 
And		DateDiff(YY,Cast(DB.DateOfBirth as DateTime),getdate()) >= 19
AND	 	DO.mapJobsID = @intJobsID

	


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
Update the RecordID's (ParentRecordID)
************************/
EXEC sp_834_Update_Linked_RecordID	@intEmployersID, 
		@intJobsID, 
		8 --8 is the INS Loop

EXEC sp_834_UpdateCountForSE		@intEmployersID, 
		@intJobsID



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
