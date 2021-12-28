create procedure stage.sp_DATAOUT_Macromedia_C03_834_BCBSMA
				(
				@intEmployersID 	as int, 
				@intJobsID 		as int,
				@intFileLoadLogID	as int,
				@intTestMode		as int,
				@intAuditMode		as int
				)


AS


/******************************************************************
Purpose :   This Proc will perform an ANSI 834 BCBSMA pull for Macromedia

Inputs  :   EmployersID,
			JobID,
			LoadLogID	
			TestModeFlag,
			AuditModeFlag
		
Returns :  	None


History	:  	Richard W Collins		10/25/2004	Created

			Richard W Collins		11/03/2004	Modified
												Removed Hyphen from elements in Loop 1000B, N104 and Loop 1000C, N104
			
			Richard W Collins		04/22/2005	Modified
												Added code to support sending loop 2310 for only new Enrollments
												Td #3810
												
			Thuy & Jason			07/28/2005	TD #4492
												Please update the value in loop 1000A N104 from 94315502 to 943155026 (add "6") to the last digit
		
Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID		int

SET 	@intEmployersID		= 62
SET	@intJobsID 		= 562

exec 	sp_Interface_Sapient_P02_SemiMonthly_Payroll @intEmployersID, @intJobsID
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
DECLARE		@intEmployersID		as int, 
		@intJobsID 		as int,
		@intFileLoadLogID	as int,
		@intTestMode		as int
SELECT		@intEmployersID 	= 62, 
		@intJobsID 		= 562,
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
					@varISA07 = '30', 
					@varISA08 = '04-1045815', 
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
					@varGS03 = '04-1045815', 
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
							@varREF02 = '006629360', 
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
					'Macromedia', 		--@varN102, 
					'ZZ', 			--@varN103, 
					'943155026', 		--@varN104, 
					@numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID

										
/*******************
	1000 B - Payer Name
*******************/
EXEC sp_834_InsertN1_1000B_PayerName	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
					'IN', 			--@varN101, 
					'BCBS of MA',		--@varN102, 
					'FI',			--@varN103, 
					'041045815',		--@varN104, 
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
							
/****************************************

	Richard W Collins

	TD# 3810

	Remove Loop 2310 for all all non-new Enrollments
	
****************************************/

--Set include in file flag to 18 for all non-new enrollments for Loop 2310 (LX mapDMTableID 83,84 and NM1 mapDMTableID =  85,86)
-- which are not marked as New

UPDATE	DataOut834LX
SET		IncludeInFile = 18
FROM	DataOut834LX
WHERE	mapJobsID = @intJobsID
AND		ISNULL(ActionFlag,'') != 'N'
AND		mapDMTableID in (83,84)  -- Loop 2310 ,LX Loop, Subscriber and Dependent


UPDATE	DataOut834NM1
SET		IncludeInFile = 18
FROM	DataOut834NM1
WHERE	mapJobsID = @intJobsID
AND		ISNULL(ActionFlag,'') != 'N'
AND		mapDMTableID in (85,86)  -- Loop 2310 ,NM1 Loop, Subscriber and Dependent



					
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
