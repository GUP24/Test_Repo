CREATE PROCEDURE stage.sp_DataOut_FBO_Holman_ANSI_834_MetLife
								(
								@intEmployersID 	as int, 
								@intJobsID 			as int,
								@intFileLoadLogID	as int,
								@intTestMode		as int,
								@intAuditMode		as int
								)


AS


/******************************************************************
Purpose :	This Proc will do a sp_DataOut_FBO_Holman_ANSI_834_MetLife Pull

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Christopher Richards	??/??/????

History:	Thuy Bui				01/30/2004	Created

			Thuy Bui				02/02/2004	Modified
												Added code to Convert the Coverage Levels based on the the Relation Type
			Thuy Bui				03/02/2004	Modified
												ISA08 = "METLIFE00093788"

Notes:		

Sample:

DECLARE	@intEmployersID	int
DECLARE	@intJobsID		int

SET @intEmployersID		= 50
SET	@intJobsID 			= 467

exec 	sp_DataOut_FBO_Holman_ANSI_834_MetLife @intEmployersID, @intJobsID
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

DECLARE	@varCurrentDate			varchar(30)

/*
DECLARE	@intEmployersID 	as int, 
		@intJobsID 			as int,
		@intFileLoadLogID	as int,
		@intTestMode		as int,
		@intAuditMode		as int
		
SELECT	@intEmployersID 	= 	50, 
		@intJobsID 			= 	467,
		@intFileLoadLogID	= 	-1,
		@intTestMode		= 	1,
		@intAuditMode		=	1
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
										@varISA02 = '', 
										@varISA03 = '00', 
										@varISA04 = '', 
										@varISA05 = 'ZZ', 
										@varISA06 = 'HOLMAN', 
										@varISA07 = 'ZZ', 
										@varISA08 = 'METLIFE00093788', 
										@varISA11 = 'U', 
										@varISA12 = '00401', 
										@varISA13 = @varIsaID, 
										@varISA14 = '1', 
										@varISA16 = ':'

/************************
	GS
************************/
EXEC @numGsRecordID = sp_834_InsertGS	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
										@varGS01 = 'BE', 
										@varGS02 = 'HOLMAN', 
										@varGS03 = 'METLIFEUIS', 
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
EXEC sp_834_InsertBGN					@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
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
													@varREF02 = 'PHOENIXF', 

													@numIsaRecordID = @numIsaRecordID, 
													@numGsRecordID = @numGsRecordID, 
													@numStRecordID = @numStRecordID, 
													@numParentRecordID = @numStRecordID						
*/


/******************
	DTP - File Effective Date
******************/
SET @varCurrentDate = CONVERT(varchar, GETDATE(), 112)

EXEC sp_834_InsertDTP_FileEffectiveDate		@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode,
											@varDTP01			= '382',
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
										'P5', 			--@varN101, 
										'HOLMAN', 		--@varN102, 
										'ZZ', 			--@varN103, 
										'210610247', 	--@varN104, 
										@numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID

										
/*******************
	1000 B - Payer Name
*******************/
EXEC sp_834_InsertN1_1000B_PayerName	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
										'IN', 			--@varN101, 
										'METLIFE',		--@varN102, 
										'FI',			--@varN103, 
										'13-5581829',	--@varN104, 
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


/************************************************
		Convert the Coverage Levels based on the the Relation Type
************************************************/
UPDATE	DO
SET		[HD06_Count] = 
			(
				SELECT 	MAX([DependentRelationID])
				FROM	DataOutSingleBAFFEmployees AS E
						INNER JOIN DataOutSingleBAFFEmployeeCoverage AS EC
							ON 	EC.[PersonsID] 		= 	E.[PersonsID]
							AND	EC.[ProductsID]		= 	'2'
							AND	EC.[OptionsID]		= 	'13'
						INNER JOIN DataOutSingleBAFFDependents AS D
							ON	D.[PersonsID] 		=	E.[PersonsID]
						INNER JOIN DataOutSingleBAFFDependentCoverage AS DC
							ON	DC.[DependentsID] 	=	D.[DependentsID]
							AND	DC.[ProductsID]		= 	EC.[ProductsID]
							AND	DC.[OptionsID]		= 	EC.[OptionsID]
				WHERE	E.[mapJobsID]	=	@intJobsID
				AND		E.[MapperID] 	= 	DO.[MapperID]
			)
FROM	DataOut834HD AS DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[IsSubscriber] = 1


UPDATE	DO
SET		[HD05_Coverage_Level_Code] = 'IND'						-- Employee Only
FROM	DataOut834HD DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		[CoverageLevelBAFFCode] = '1'


UPDATE	DO
SET		[HD05_Coverage_Level_Code] = 
			CASE [CoverageLevelBAFFCode]
				WHEN 5 THEN 									-- Family
					CASE DR.[eeDependentRelationID]
						WHEN 1 THEN 'ECH'
						WHEN 2 THEN 'FAM'
						ELSE [HD05_Coverage_Level_Code]
					END
				WHEN 15 THEN 									-- Employee + 1
					CASE DR.[eeDependentRelationID]
						WHEN 1 THEN 'E1D'						-- Dependent is child
						WHEN 2 THEN 'ESP'						-- Dependent is spouse
						ELSE [HD05_Coverage_Level_Code]
					END
			END
FROM	DataOut834HD DO
		INNER JOIN cameeDependentRelation DR
			ON DO.[HD06_Count] = DR.[eeDependentRelationID]
WHERE	DO.[mapJobsID] = @intJobsID


--Clear the HD06 Field
UPDATE	DO
SET		[HD06_Count] = NULL
FROM	DataOut834HD DO
WHERE	[mapJobsID] = @intJobsID
AND		[HD06_Count] IS NOT NULL


/************************************************
		Populate INS17 if family members have the same birthdate
************************************************/
create table #tmpDependents(DependentsMapperID	uniqueidentifier)
      
INSERT	INTO #tmpDependents
SELECT	DISTINCT DependentsMapperID
FROM	DataOutSingleBAFFDependents
WHERE	[mapJobsID] = @intJobsID
GROUP BY
		DependentsMapperID
HAVING COUNT(DateOfBirth) > 1

UPDATE	DO
SET		[INS17_Number] = DE.[DependentOrder]
FROM	DataOut834INS AS DO
		INNER JOIN #tmpDependents AS tDE
			ON	tDE.[DependentsMapperID] = DO.[DependentsMapperID]
		INNER JOIN DataOutSingleBAFFDependents AS DE
			ON 	DE.[mapJobsID] 			= DO.[mapJobsID]
			AND	DE.[DependentsMapperID] = tDE.[DependentsMapperID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[IsSubscriber] = 0


DROP TABLE #tmpDependents


/************************************************
		Clear out invalid other phone field PER06_Comm_Number
************************************************/
/*
UPDATE	DO
SET		[PER07_Comm_Number_Qual] = NULL,
		[PER08_Comm_Number] = NULL
FROM	DataOut834PER AS DO
WHERE	[mapJobsID] = @intJobsID
AND		[PER08_Comm_Number] = '9999999999'
*/


/************************************************
		Clear out invalid work phone field PER06_Comm_Number
************************************************/
/*
UPDATE	DO
SET		[PER05_Comm_Number_Qual] = NULL,
		[PER06_Comm_Number] = NULL
FROM	DataOut834PER AS DO
WHERE	[mapJobsID] = @intJobsID
AND		[PER06_Comm_Number] = '9999999999'
*/


/************************************************
		Clear out invalid home phone field PER06_Comm_Number
************************************************/
/*
UPDATE	DO
SET		[PER03_Comm_Number_Qual] = NULL,
		[PER04_Comm_Number] = NULL
FROM	DataOut834PER AS DO
		INNER JOIN #tmpPhone1 AS tP
			ON tP.[MapperID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[PER04_Comm_Number] = '9999999999'
*/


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
