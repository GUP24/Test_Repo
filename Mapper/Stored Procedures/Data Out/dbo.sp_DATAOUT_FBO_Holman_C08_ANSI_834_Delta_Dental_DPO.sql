create procedure stage.sp_DATAOUT_FBO_Holman_C08_ANSI_834_Delta_Dental_DPO
								(
								@intEmployersID 	as int, 
								@intJobsID 			as int,
								@intFileLoadLogID	as int,
								@intTestMode		as int,
								@intAuditMode		as int
								)


AS


/******************************************************************
Purpose :	This Proc will do a sp_DATAOUT_FBO_Holman_C08_ANSI_834_Delta_Dental_DPO Pull

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Christopher Richards	??/??/????

History:	Thuy Bui			02/12/2004	Created

		Thuy Bui			03/09/2004	Modified
		HD05_Coverage_Level_Code for CoverageLevelID = 1

		Thuy Bui			04/08/2004	Modified
		"we want the 348 date to be the first of the month that a change occurs, 
		and for the dependent, the 348 date would be the actual date"

		Nathan Johnson			04/30/2004	Modified
		Changed @varIsaID to use sp_834_GetInterchangeCtrlNumber
		
		Richard W Collins		02/23/2005	Modified
		Removed hyphen from Loop 1000C, N104 per TD#3305



Notes:		

Sample:

DECLARE	@intEmployersID	int
DECLARE	@intJobsID		int

SET @intEmployersID		= 50
SET	@intJobsID 			= 472

exec 	sp_DATAOUT_FBO_Holman_C08_ANSI_834_Delta_Dental_DPO @intEmployersID, @intJobsID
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
		@intJobsID 			= 	472,
		@intFileLoadLogID	= 	-1,
		@intTestMode		= 	1,
		@intAuditMode		=	1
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
										@varISA02 = '', 
										@varISA03 = '00', 
										@varISA04 = '', 
										@varISA05 = 'ZZ', 
										@varISA06 = '01-0278678', 
										@varISA07 = 'ZZ', 
										@varISA08 = '942411167', 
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
										@varGS02 = '01-0278678', 
										@varGS03 = '942411167', 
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
EXEC sp_834_InsertREF_TransactionSetPolicyNumber	@intEmployersID, @intJobsID, 
													@intFileLoadLogID, @intTestMode, 
													@varREF02 = 'FL0157100001', 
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
										'DELTA DENTAL INSURANCE COMPANY',		--@varN102, 
										'FI',			--@varN103, 
										'942411167',	--@varN104, 
										@numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID

/*******************
	1000 C - TPA / Broker Name
*******************/
EXEC @num1000C = sp_834_InsertN1_1000C_TPABrokerName	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
														'TV',					--@varN101, 
														'UNUMPROVIDENT CAMPUS',	--@varN102, 
														'FI',					--@varN103, 
														'010278678',			--@varN104, 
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
/*
UPDATE	DO
SET		[HD06_Count] = 
			(
				SELECT 	MAX([DependentRelationID])
				FROM	DataOutSingleBAFFEmployees AS E
						INNER JOIN DataOutSingleBAFFEmployeeCoverage AS EC
							ON 	EC.[PersonsID] 		= 	E.[PersonsID]
							AND	EC.[ProductsID]		= 	'2'
							AND	EC.[OptionsID]		= 	'12'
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
SET		[HD05_Coverage_Level_Code] = 
			CASE [CoverageLevelBAFFCode]
				WHEN '5' THEN 									-- Family
					CASE DR.[eeDependentRelationID]
						WHEN 1 THEN 'ECH'
						WHEN 2 THEN 'FAM'
						ELSE [HD05_Coverage_Level_Code]
					END
				WHEN '15' THEN 									-- Employee + 1
					CASE DR.[eeDependentRelationID]
						WHEN 1 THEN 'ECH'						-- Dependent is child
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
*/


/************************
		There other change deals with the address logic.  
		It needs to be changed to: 
		If a dependent has a different address then the subscriber (employee), 
		then only pass the subscriber’s address.  
		Do not pass the different dependent address.
************************/
UPDATE	DOD
SET		N301_Address_Information = DOP.N301_Address_Information
FROM	DataOut834N3 AS DOP
		INNER JOIN DataOut834N3 AS DOD
			ON	DOD.PersonsMapperID = DOP.PersonsMapperID
			AND	DOD.IsSubscriber = 0
			AND	DOD.N301_Address_Information != DOP.N301_Address_Information
WHERE	DOP.mapjobsid = @intJobsID
AND		DOP.IsSubscriber = 1


UPDATE	DOD
SET		N401_City_Name = DOP.N401_City_Name
FROM	DataOut834N4 AS DOP
		INNER JOIN DataOut834N4 AS DOD
			ON	DOD.PersonsMapperID = DOP.PersonsMapperID
			AND	DOD.IsSubscriber = 0
			AND	ISNULL(DOD.N401_City_Name, '') 	!= 	ISNULL(DOP.N401_City_Name, '')
WHERE	DOP.mapjobsid = @intJobsID
AND		DOP.IsSubscriber = 1


UPDATE	DOD
SET		N402_State_Or_Prov_Code = DOP.N402_State_Or_Prov_Code
FROM	DataOut834N4 AS DOP
		INNER JOIN DataOut834N4 AS DOD
			ON	DOD.PersonsMapperID = DOP.PersonsMapperID
			AND	DOD.IsSubscriber = 0
			AND	ISNULL(DOD.N402_State_Or_Prov_Code, '') 	!= 	ISNULL(DOP.N402_State_Or_Prov_Code, '')
WHERE	DOP.mapjobsid = @intJobsID
AND		DOP.IsSubscriber = 1


UPDATE	DOD
SET		N403_Postal_Code = DOP.N403_Postal_Code
FROM	DataOut834N4 AS DOP
		INNER JOIN DataOut834N4 AS DOD
			ON	DOD.PersonsMapperID = DOP.PersonsMapperID
			AND	DOD.IsSubscriber = 0
			AND	ISNULL(DOD.N403_Postal_Code, '') 	!= 	ISNULL(DOP.N403_Postal_Code, '')
WHERE	DOP.mapjobsid = @intJobsID
AND		DOP.IsSubscriber = 1


---------------------------------------------------------------------------------------
--  njohnson 4/14/2004
--  DTP 348 should always be the first day of the month on which the file is sent,
--  the only exception being if the CoverageBeginDate is after the first of the month.
---------------------------------------------------------------------------------------
DECLARE @FirstOfMonth VARCHAR(8)
SET @FirstOfMonth = LEFT(CONVERT(VARCHAR, GETDATE(), 112)  ,6) + '01'

UPDATE DO
SET DTP03_Date_Time_Period = CONVERT(VARCHAR, dbo.mapMaxDate(DTP03_Date_Time_Period, @FirstOfMonth), 112)
FROM DataOut834DTP DO
WHERE DO.mapJobsID = @intJobsID
AND DTP01_Date_Time_Qualifier = '348'

---------------------------------------------------------------------------------------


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
								

/*
UPDATE	DO
SET		[HD05_Coverage_Level_Code] = 'EMP'
FROM	DataOut834HD DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[CoverageLevelBAFFCode] = '1'
AND		DO.[HD05_Coverage_Level_Code] IS NULL
AND		DO.[IsSubscriber] = 1
*/


/************************
		"we want the 348 date to be the first of the month that a change occurs, 
		and for the dependent, the 348 date would be the actual date"
		DTP03_Date_Time_Period
************************/
UPDATE	DODTPE
SET		[DTP03_Date_Time_Period] = LEFT(DODTPN.[DTP03_Date_Time_Period], 6) + '01'
FROM	DataOut834DTP AS DODTPN
		INNER JOIN DataOut834DTP AS DODTPE
			ON 	DODTPE.[mapJobsID] 					= 	DODTPN.[mapJobsID]
			AND DODTPE.[PersonsMapperID] 			= 	DODTPN.[PersonsMapperID]
			AND	DODTPE.[DTP01_Date_Time_Qualifier] 	= 	'348'
			AND	ISNULL(DODTPE.[ActionFlag], '') 	!= 	'N'
WHERE	DODTPN.[mapJobsID] = @intJobsID
AND		DODTPN.[IsSubscriber] = 0
AND		DODTPN.[DTP01_Date_Time_Qualifier] = '348'
AND		ISNULL(DODTPN.[ActionFlag], '') = 'N'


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
