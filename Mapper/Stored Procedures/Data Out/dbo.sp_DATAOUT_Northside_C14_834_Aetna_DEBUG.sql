create procedure stage.sp_DATAOUT_Northside_C14_834_Aetna_DEBUG
				(
				@intEmployersID 	as int, 
				@intJobsID 			as int,
				@intFileLoadLogID	as int,
				@intTestMode		as int,
				@intAuditMode		as int
				)


AS


/******************************************************************
Purpose :   This Proc will 

Inputs  :   EmployersID,
			JobID,
			LoadLogID	
			TestModeFlag,
			AuditModeFlag
		
Returns :   None


History	:   Nathan Johnson		07/23/2004	Created
		
			Richard W. Collins	12/28/2004	Modified
			Changed logic to error out any coverage records with
			coverage end date before 1/1/2005 and not on or before 1/1/2005
		
			Richard W. Collins	05/23/2005	Modified
			Fixed a bug in the DTP303,348 logic per TD #4003
			
			Richard W Collins	11/02/2005	Modified
			TD #311, ITG 32006:
			Fixed a bug in the DTP303,348 logic where the max date of DTP 303 was being
			populated to DTP348
			
			Richard W Collins	1/16/2006	Modified
			Added Debug Calls


*******************************************************************/
DECLARE @varDB                  varchar(150)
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
DECLARE	@varDebugLinkedRecordID	varchar(20)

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

exec sp_br_DebugPoint @intEmployersID, @intJobsID, 'Delete Tables for Job'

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
					@varISA08 = '0724816', 
					@varISA11 = 'U', 
					@varISA12 = '00401', 
					@varISA13 = @varIsaID, 
					@varISA14 = '0', 
					@varISA16 = '>'

exec sp_br_DebugPoint @intEmployersID, @intJobsID, 'Insert ISA'

/************************
	GS
************************/
EXEC @numGsRecordID = sp_834_InsertGS	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
					@varGS01 = 'BE', 
					@varGS02 = '01-0278678', 
					@varGS03 = 'NORTHSIDE ISD', 
					@varGS06 = @varGsID, 
					@varGS07 = 'X', 
					@varGS08 = '004010X095A1', 
					@numIsaRecordID = @numIsaRecordID, 
					@numParentRecordID = @numIsaRecordID


exec sp_br_DebugPoint @intEmployersID, @intJobsID, 'Insert GS'

					
/***********************
	ST
***********************/
EXEC @numStRecordID = sp_834_InsertST	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
					@varST02 = @varStID, 
					@numIsaRecordID = @numIsaRecordID, 
					@numGsRecordID = @numGsRecordID, 
					@numParentRecordID = @numGsRecordID


exec sp_br_DebugPoint @intEmployersID, @intJobsID, 'Insert ST'

					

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




exec sp_br_DebugPoint @intEmployersID, @intJobsID, 'Insert BGN'

					


/*********************
	BGN
*********************/
EXEC sp_834_InsertREF_TransactionSetPolicyNumber	@intEmployersID, @intJobsID, 
							@intFileLoadLogID, @intTestMode, 
							@varREF02 = '0724816+US+0319855', 
							@numIsaRecordID = @numIsaRecordID, 
							@numGsRecordID = @numGsRecordID, 
							@numStRecordID = @numStRecordID, 
							@numParentRecordID = @numStRecordID						



exec sp_br_DebugPoint @intEmployersID, @intJobsID, 'Insert TransactionSetPolicy #'

					

/******************
	DTP - File Effective Date
******************/
DECLARE @varCurrentDate DateTime
--SET @varCurrentDate = CONVERT(varchar, GETDATE(), 112)
SET @varCurrentDate = CONVERT(varchar, dbo.mapMaxDate(GETDATE(), cast('1/1/2005' as datetime)), 112)

EXEC sp_834_InsertDTP_FileEffectiveDate		@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode,
						@varDTP01		= '007',
						-- @varDTP03		= '20000101',
						@varDTP03		= @varCurrentDate,
						@numIsaRecordID 	= @numIsaRecordID, 
						@numGsRecordID 		= @numGsRecordID, 
						@numStRecordID 		= @numStRecordID, 
						@numParentRecordID 	= @numStRecordID


exec sp_br_DebugPoint @intEmployersID, @intJobsID, 'Insert File effective date'

					

/*******************
	1000 A - Sponsor Name
*******************/
EXEC sp_834_InsertN1_1000A_SponsorName	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
					'P5', 			--@varN101, 
					'NORTHSIDE ISD',	--@varN102, 
					'ZZ', 			--@varN103, 
					'746015904', 		--@varN104, 
					@numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID

										

exec sp_br_DebugPoint @intEmployersID, @intJobsID, 'Insert 1000A'

					

/*******************
	1000 B - Payer Name
*******************/
EXEC sp_834_InsertN1_1000B_PayerName	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
					'IN', 			--@varN101, 
					'AETNA',		--@varN102, 
					'FI',			--@varN103, 
					'953402799',		--@varN104, 
					@numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID


exec sp_br_DebugPoint @intEmployersID, @intJobsID, 'Insert 1000B'

					

/*******************
	1000 C - TPA / Broker Name
*******************/
EXEC @num1000C = sp_834_InsertN1_1000C_TPABrokerName	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
					'TV',			--@varN101, 
					'UnumProvident Campus',	--@varN102, 
					'FI',			--@varN103, 
					'010278678',		--@varN104, 
					@numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID



exec sp_br_DebugPoint @intEmployersID, @intJobsID, 'Insert 1000C'

					

/************************************************
	***************************************
		Insert the Dynamic Mapping Group 1
	***************************************
************************************************/
EXEC sp_br_DynamicMapping	@intEmployersID, 
				@intJobsID, 
				@intFileLoadLogID, 
				1

				

exec sp_br_DebugPoint @intEmployersID, @intJobsID, 'Dynamic Mapping'

					

---------------------------------------------------------------------------------------------
-- DTP 303 and 348 should be the greatest of CoverageBeginDate, CoverageChangeDate,
-- and CoverageEndDate for any Subscriber or his Dependent.  DTP 349 should only be
-- sent for the members with actual CoverageEndDates.  Refer to the Dynamic Mapping,
-- I used the dbo.mapMax3Date to insert the greatest of these dates for each member
-- (on DTP 303 and 348), and here I am setting the value of DTP 303 and 348 to the 
-- greatest of all of these for each "family".


UPDATE DO
SET DTP03_Date_Time_Period = CONVERT(VARCHAR, a.NewValue, 112)
FROM DataOut834DTP DO
JOIN 	(
						-- 	Richard W Collins	5/23/2005	
						--	Added cast to force Date comparison - TD #4003
	SELECT SubscriberMapperID, 'NewValue' = MAX(ISNULL(Cast(DTP03_Date_Time_Period as datetime), '')), DTP01_Date_Time_Qualifier
--	SELECT SubscriberMapperID, 'NewValue' = MAX(ISNULL(DTP03_Date_Time_Period as datetime, ''))
	FROM DataOut834DTP
	WHERE mapJobsID = @intJobsID
	GROUP BY SubscriberMapperID,DTP01_Date_Time_Qualifier
	)a 
ON a.SubscriberMapperID = DO.SubscriberMapperID
AND a.DTP01_Date_Time_Qualifier = DO.DTP01_Date_Time_Qualifier
WHERE DO.mapJobsID = @intJobsID
-- ADDED per TD #311 (BAEDI)
AND a.DTP01_Date_Time_Qualifier IN ('303', '348')
---------------------------------------------------------------------------------------------



exec sp_br_DebugPoint @intEmployersID, @intJobsID, 'Custom DTP 303/348 Logic'

					


--Conversions
EXEC sp_834_Conversion		@intJobsID


exec sp_br_DebugPoint @intEmployersID, @intJobsID, '834 Conversions'

					

EXEC sp_834_FieldConversion_DEBUG	@intEmployersID, 
				@intJobsID



exec sp_br_DebugPoint @intEmployersID, @intJobsID, '834 Field conversions'

					

--Track Changes
EXEC sp_TrackChanges_834_Standard	@intEmployersID, 
					@intJobsID,
					@intTestMode,
					@intFileLoadLogID,
					@intAuditMode
							


exec sp_br_DebugPoint @intEmployersID, @intJobsID, 'Track changes'

					


/*  

	Remove all Terms prior to 1/1/2005

*/

UPDATE		DataOut834INS
SET		IncludeInFile = 47
FROM		DataOut834DTP 	DTP
INNER JOIN	DataOut834INS	INS on DTP.PersonsMapperID = INS.PersonsMapperID
AND				INS.mapJobsID =	DTP.mapJobsID
WHERE		DTP.mapJobsID = @intJobsID
AND		Cast(DTP.DTP03_Date_Time_Period as datetime) < cast('1/1/2005' as datetime)
--AND		Cast(DTP.DTP03_Date_Time_Period as datetime) <= cast('1/1/2005' as datetime)
AND		DTP.mapSegmentID = 48
AND		DTP.DTP01_Date_Time_Qualifier = '349'


exec sp_br_DebugPoint @intEmployersID, @intJobsID, 'Custom Logic: Remove Terms prior to 1/1/05'

					

-- Remove entire Transaction from the file where INS.IncludeInFile = 88....
EXEC sp_834_ChangeIncludeInFileFlag	@intEmployersID,
					@intJobsID,
					'DataOut834INS',
					47	


exec sp_br_DebugPoint @intEmployersID, @intJobsID, 'Custom Logic: Remove entire transaction'

					

/************************
	SE
************************/
EXEC sp_834_InsertSE	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
			@varSE02 	= @varStID, 
			@numIsaRecordID = @numIsaRecordID, 
			@numGsRecordID 	= @numGsRecordID, 
			@numStRecordID 	= @numStRecordID, 
			@numParentRecordID = @numStRecordID--@numGsRecordID



exec sp_br_DebugPoint @intEmployersID, @intJobsID, 'Insert SE'

					

/************************
	GE
************************/
EXEC sp_834_InsertGE	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
			@varGE02 	= @varGsID, 
			@numIsaRecordID = @numIsaRecordID, 
			@numGsRecordID 	= @numGsRecordID, 
			@numParentRecordID = @numGsRecordID--@numIsaRecordID



exec sp_br_DebugPoint @intEmployersID, @intJobsID, 'Insert GE'

					

/************************
	IEA
************************/
EXEC sp_834_InsertIEA	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode,
			@varIEA02 = @varIsaID,
			@numIsaRecordID = @numIsaRecordID



exec sp_br_DebugPoint @intEmployersID, @intJobsID, 'Insert IEA'

					

/************************
Update the RecordID's (ParentRecordID)
************************/
--DebugLinkedRecordID

exec	sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'DebugLinkedRecordID', @varDebugLinkedRecordID OUTPUT

IF ISNULL(@varDebugLinkedRecordID,0) != 1
	BEGIN
	
		EXEC sp_834_Update_Linked_RecordID	@intEmployersID, 
					@intJobsID, 
					8 --8 is the INS Loop
		
		exec sp_br_DebugPoint @intEmployersID, @intJobsID, 'Update linked record IDs'		
		
		
		EXEC sp_834_UpdateCountForSE		@intEmployersID, 
							@intJobsID
								
		exec sp_br_DebugPoint @intEmployersID, @intJobsID, 'Update SE Count'

	END

--Archive the data in the Tables
EXEC sp_br_Archive834DataOut		@intJobsID,
					@intTestMode



exec sp_br_DebugPoint @intEmployersID, @intJobsID, 'Archived DataOut834xxx'

					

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
