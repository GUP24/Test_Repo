CREATE PROCEDURE stage.sp_DATAOUT_PLIC_C02_834_BCBSMA
				(
				@intEmployersID 	as int, 
				@intJobsID 			as int,
				@intFileLoadLogID	as int,
				@intTestMode		as int,
				@intAuditMode		as int
				)


AS


/******************************************************************
Purpose :   This Proc will ,

Inputs  :   EmployersID,
		JobID,
		LoadLogID	
		TestModeFlag,
		AuditModeFlag
		
Returns :   None


History	:   Nathan Johnson 	08/06/2004	Created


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
EXEC sp_834_InsertREF_TransactionSetPolicyNumber	@intEmployersID, @intJobsID, 
							@intFileLoadLogID, @intTestMode, 
							@varREF02 = '12357', 
							@numIsaRecordID = @numIsaRecordID, 
							@numGsRecordID = @numGsRecordID, 
							@numStRecordID = @numStRecordID, 
							@numParentRecordID = @numStRecordID						


/******************
	DTP - File Effective Date
******************/
/*
DECLARE @varCurrentDate DateTime
SET @varCurrentDate = CONVERT(varchar, GETDATE(), 112)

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
					'P5', 					--@varN101, 
					'Phoenix Life Insurance Company', 	--@varN102, 
					'ZZ', 					--@varN103, 
					'060493340', 				--@varN104, 
					@numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID

										
/*******************
	1000 B - Payer Name
*******************/
EXEC sp_834_InsertN1_1000B_PayerName	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
					'IN', 			--@varN101, 
					'BCBS of MA',		--@varN102, 
					'FI',			--@varN103, 
					'04-1045815',		--@varN104, 
					@numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID

/*******************
	1000 C - TPA / Broker Name
*******************/
EXEC @num1000C = sp_834_InsertN1_1000C_TPABrokerName	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
					'TV',			--@varN101, 
					'UnumProvident Campus',	--@varN102, 
					'FI',			--@varN103, 
					'01-0278678',		--@varN104, 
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




/***************
Move the Dep up to the Subscriber if they don't have a Subscriber in the File
***************/
/* ----- OLD WAY.... ------
-- Move Surviving Dep. to Subscriber Position
UPDATE	D_INS
SET 	INS01_Yes_No_Cond_Resp_Code = 'Y',
	INS02_Individual_Relat_Code = '18'
FROM	DataOut834INS S_INS
	INNER JOIN DataOut834INS D_INS
		ON S_INS.mapJobsID = D_INS.mapJobsID
		AND D_INS.PersonsMapperID = S_INS.PersonsMapperID
WHERE	S_INS.mapJobSID = @intJobsID
AND	S_INS.IsSubscriber = 1
AND	D_INS.IsSubscriber = 0
AND	S_INS.INS12_Date_Time_Period IS NOT NULL

-- Update HD05 for Surviving Dep.
UPDATE	HD
SET	HD05_Coverage_Level_Code = 'IND'
FROM	DataOut834HD HD
	INNER JOIN DataOut834INS INS
		ON INS.mapJobsID = HD.mapJobsID 
		AND INS.MapperID = HD.MapperID
WHERE	INS.mapjobsID = @intJobsID
AND	INS.INS01_Yes_No_Cond_Resp_Code = 'Y'
AND	INS.IsSubscriber = 0
*/


--Conversions
EXEC sp_834_Conversion		@intJobsID

EXEC sp_834_FieldConversion	@intEmployersID, 
				@intJobsID


/* Surviving Dependent logic */

-- Table to hold IDs for families WITH Surviving Spouse.
declare @DeadPeopleWithSpouse table (	PersonsMapperID uniqueidentifier, 
					DependentsMapperID uniqueidentifier,
					SpouseSSN varchar(12) )
insert into @DeadPeopleWithSpouse
	select 	S_INS.PersonsMapperID, 
		D_INS.DependentsMapperID,
		REPLACE(DE.DependentSSN, '-', '')
	FROM	DataOut834INS S_INS
		INNER JOIN DataOut834INS D_INS
			ON S_INS.mapJobsID = D_INS.mapJobsID
			AND D_INS.PersonsMapperID = S_INS.PersonsMapperID
		INNER JOIN DataOutBAFFDependents DE                ---- Change to SINGLE ----
			ON DE.mapJobsID = D_INS.mapJobsID
			AND D_INS.DependentsMapperID = DE.DependentsMapperID
	WHERE	S_INS.mapJobSID = @intJobsID
	AND	S_INS.IsSubscriber = 1
	AND	D_INS.IsSubscriber = 0
	AND 	S_INS.IncludeInFile = 1
	AND 	D_INS.IncludeInFile = 1
	AND	S_INS.INS12_Date_Time_Period IS NOT NULL
	AND	D_INS.INS02_Individual_Relat_Code IN ('01', '53')


-- Table to hold IDs for families with NO Surviving Spouse.
declare @DeadPeopleNoSpouse table (	PersonsMapperID uniqueidentifier, 
					DependentsMapperID uniqueidentifier,
					ChildSSN varchar(12) )
insert into @DeadPeopleNoSpouse
	select 	S_INS.PersonsMapperID, 
		D_INS.DependentsMapperID,
		REPLACE(DE.DependentSSN, '-', '')
	FROM	DataOut834INS S_INS
		INNER JOIN DataOut834INS D_INS
			ON S_INS.mapJobsID = D_INS.mapJobsID
			AND D_INS.PersonsMapperID = S_INS.PersonsMapperID
		INNER JOIN DataOutBAFFDependents DE                ---- Change to SINGLE ----
			ON DE.mapJobsID = D_INS.mapJobsID
			AND D_INS.DependentsMapperID = DE.DependentsMapperID
	WHERE	S_INS.mapJobSID = @intJobsID
	AND	S_INS.IsSubscriber = 1
	AND	D_INS.IsSubscriber = 0
	AND 	S_INS.IncludeInFile = 1
	AND 	D_INS.IncludeInFile = 1
	AND	S_INS.INS12_Date_Time_Period IS NOT NULL
	and 	D_INS.SubscriberMapperID not in (select PersonsMapperID from @DeadPeopleWithSpouse)


-- Move Surviving Spouse to Policy-holder position.
UPDATE	INS
SET 	INS01_Yes_No_Cond_Resp_Code = 'Y',
	INS02_Individual_Relat_Code = '18'
FROM	DataOut834INS INS
WHERE 	INS.mapJobsID = @intJobsID
AND	INS.IsSubscriber = 0
AND	INS.IncludeInFile = 1
AND	INS.INS02_Individual_Relat_Code IN ('01', '53')
AND	INS.PersonsMapperID IN (select PersonsMapperID from @DeadPeopleWithSpouse)


-- Move non-spouse dependents of families (with S.Spouse) "underneath" the
-- S.Spouse (who is the new policy-holder) by updating the REF02's for SSN.
UPDATE	REF
SET	REF02_Reference_Ident = t.SpouseSSN
FROM	DataOut834REF REF
INNER JOIN @DeadPeopleWithSpouse t
--	ON t.DependentsMapperID = REF.DependentsMapperID
	ON t.PersonsMapperID = REF.PersonsMapperID
WHERE	REF.mapJobsID = @intJobsID
AND	REF.IsSubscriber = 0
AND	REF.IncludeInFile = 1
AND	REF.REF01_Reference_Ident_Qual = '0F'

-- Move dependents who are in a family with no surviving spouse to 
-- the policy-holder position.
UPDATE	INS
SET 	INS01_Yes_No_Cond_Resp_Code = 'Y',
	INS02_Individual_Relat_Code = '18'
FROM	DataOut834INS INS
WHERE 	INS.mapJobsID = @intJobsID
AND	INS.IsSubscriber = 0
AND	INS.IncludeInFile = 1
--AND	INS.INS02_Individual_Relat_Code IN ('01', '53')
AND	INS.PersonsMapperID IN (select PersonsMapperID from @DeadPeopleNoSpouse)

-- Update REF02 to each Dependent's SSN because they are now the policy holder.
UPDATE	REF
SET	REF02_Reference_Ident = t.ChildSSN
FROM	DataOut834REF REF
INNER JOIN @DeadPeopleNoSpouse t
--	ON t.DependentsMapperID = REF.DependentsMapperID
	ON t.PersonsMapperID = REF.PersonsMapperID
WHERE	REF.mapJobsID = @intJobsID
AND	REF.IsSubscriber = 0
AND	REF.IncludeInFile = 1
AND	REF.REF01_Reference_Ident_Qual = '0F'
------------------------------------------------------------------
UPDATE	HD
SET	HD05_Coverage_Level_Code = 'IND'
FROM	DataOut834HD HD
	INNER JOIN DataOut834INS INS
		ON INS.mapJobsID = HD.mapJobsID 
		AND INS.MapperID = HD.MapperID
WHERE	INS.mapjobsID = @intJobsID
AND	INS.INS01_Yes_No_Cond_Resp_Code = 'Y'
AND	INS.IsSubscriber = 0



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
