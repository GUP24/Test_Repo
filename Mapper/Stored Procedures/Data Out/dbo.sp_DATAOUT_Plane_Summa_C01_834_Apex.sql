   
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_DATAOUT_Plane_Summa_C01_834_Apex]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_DATAOUT_Plane_Summa_C01_834_Apex]
GO



CREATE PROCEDURE [dbo].[sp_DATAOUT_Plane_Summa_C01_834_Apex]
	(
		@intEmployersID 	as int, 
		@intJobsID 			as int,
		@intFileLoadLogID	as int,
		@intTestMode		as int,
		@intAuditMode		as int
	)


AS


/******************************************************************
Purpose :   This Proc will process a PLANE Data Return by pulling the 834 file for Apex based on the BAFF file from Summa Health Systems

Inputs  :   EmployersID,
			JobID,
			LoadLogID	
			TestModeFlag,
			AuditModeFlag
		
Returns :   None


History	:   Richard W Collins		02/08/2006	Created

Notes:		

Sample:

DECLARE	@intEmployersID	int
DECLARE	@intJobsID		int

SET @intEmployersID		= 10002
SET	@intJobsID 			= 846

exec 	sp_DATAOUT_Plane_Summa_C01_834_Apex	 @intEmployersID, 	@intJobsID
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
SELECT	@intEmployersID 	= 	10002, 
		@intJobsID 			= 	785,
		@intFileLoadLogID	= 	-1,
		@intTestMode		= 	1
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
	SET	@varBGN08 = '2'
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
					@varISA06 = '265689626', 
					@varISA07 = 'ZZ', 
					@varISA08 = '95202', 
					@varISA11 = 'U', 
					@varISA12 = '00401', 
					@varISA13 = '000000001', 
					@varISA14 = '0', 
					@varISA16 = '>'
					

/************************
	GS
************************/
EXEC @numGsRecordID = sp_834_InsertGS	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
					@varGS01 = 'BE', 
					@varGS02 = '265689626M', 
					@varGS03 = '95202', 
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
UPDATE		BGN
SET			BGN.[BGN05_Time_Code] = 'ES'
FROM		DataOut834BGN BGN
WHERE		BGN.[mapJobsID] = @intJobsID

						
/*********************
	BGN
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
DECLARE @varCurrentDate DateTime
SET @varCurrentDate = CONVERT(varchar, GETDATE(), 112)

EXEC sp_834_InsertDTP_FileEffectiveDate		@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode,
											@varDTP01		= '007',
											@varDTP03		= '20060401',
											--@varDTP03		= @varCurrentDate,
											@numIsaRecordID 	= @numIsaRecordID, 
											@numGsRecordID 		= @numGsRecordID, 
											@numStRecordID 		= @numStRecordID, 
											@numParentRecordID 	= @numStRecordID


/*******************
	1000 A - Sponsor Name
*******************/
EXEC sp_834_InsertN1_1000A_SponsorName	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
										'P5', 			--@varN101, 
										'', 		--@varN102, 
										'ZZ', 			--@varN103, 
										'340714755', 		--@varN104, 
										@numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID

										
/*******************
	1000 B - Payer Name
*******************/
EXEC sp_834_InsertN1_1000B_PayerName	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
										'IN', 			--@varN101, 
										'Summa Care',		--@varN102, 
										'FI',			--@varN103, 
										'341726655',	--@varN104, 
										@numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID


/*******************
	1000 C - TPA / Broker Name
*******************/
/*
EXEC @num1000C = sp_834_InsertN1_1000C_TPABrokerName	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
										'TV',			--@varN101, 
										'UnumProvident Campus',	--@varN102, 
										'FI',			--@varN103, 
										'62-1848256',		--@varN104, 
										@numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID
*/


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
/*
EXEC sp_TrackChanges_834_Standard	@intEmployersID, 
									@intJobsID,
									@intTestMode,
									@intFileLoadLogID,
									@intAuditMode
									
*/

UPDATE	DO
SET		IncludeInFile = 1
FROM	DataOut834DTP DO
WHERE	mapJobsID = @intJobsID
AND		DTP01_Date_Time_Qualifier = '349'
AND		DTP03_Date_Time_Period IS NOT NULL
AND		ActionFlag = 'N'
			
-- Per CG Set INS03 = 024 for EC records with ProductsID = 1 and OptionsID = 99
-- Subscribers
UPDATE	INS
SET		INS03_Maintenance_Type_Code = '024'
FROM 	DataOut834INS INS
		INNER JOIN DataOutSingleBAFFEmployees BAFFEM	
				ON 	BAFFEM.[mapJobsID] = INS.[mapJobsID]
				AND	BAFFEM.[PersonsMapperID] = INS.[PersonsMapperID]		
		INNER JOIN DataOutSingleBAFFEmployeeCoverage BAFFEC	
				ON 	BAFFEM.[mapJobsID] = BAFFEC.[mapJobsID]
				AND 	BAFFEM.MapperID = BAFFEC.[MapperID]
WHERE	INS.[mapJobsID] = @intJobsID
AND		BAFFEC.OptionsID = '99'
AND		BAFFEC.ProductsID = '1'
AND		INS.[IsSubscriber] = 1

-- Dependents
UPDATE	INS
SET		INS03_Maintenance_Type_Code = '024'
FROM 	DataOut834INS INS
		INNER JOIN DataOutSingleBAFFEmployees BAFFEM	
				ON 	BAFFEM.[mapJobsID] = INS.[mapJobsID]
				AND	BAFFEM.[PersonsMapperID] = INS.[PersonsMapperID]		
		INNER JOIN DataOutSingleBAFFEmployeeCoverage BAFFEC	
				ON 	BAFFEM.[mapJobsID] = BAFFEC.[mapJobsID]
				AND BAFFEM.MapperID = BAFFEC.[MapperID]
		INNER JOIN DataOutSingleBAFFDependents BAFFDE 		
				ON BAFFEM.mapJobsID = BAFFDE.mapJobsID
				AND BAFFEM.PersonsMapperID = BAFFDE.PersonsMapperID
		INNER JOIN DataOutSingleBAFFDependentCoverage BAFFDC 	
				ON BAFFDE.mapJobsID = BAFFDC.mapJobsID
				AND BAFFDE.MapperID = BAFFDC.MapperID
				AND	BAFFEC.ProductsID = BAFFDC.ProductsID		
WHERE	INS.[mapJobsID] = @intJobsID
AND		BAFFDC.OptionsID = '99'
AND		BAFFDC.ProductsID = '1'
AND		INS.[IsSubscriber] = 0
							
-- Per CG Set INS03 = 030 for EC records with ProductsID = 1 and OptionsID != 99
-- Subscribers
UPDATE	INS
SET		INS03_Maintenance_Type_Code = '001'
FROM 	DataOut834INS INS
		INNER JOIN DataOutSingleBAFFEmployees BAFFEM	
				ON 	BAFFEM.[mapJobsID] = INS.[mapJobsID]
				AND	BAFFEM.[PersonsMapperID] = INS.[PersonsMapperID]		
		INNER JOIN DataOutSingleBAFFEmployeeCoverage BAFFEC	
				ON 	BAFFEM.[mapJobsID] = BAFFEC.[mapJobsID]
				AND BAFFEM.MapperID = BAFFEC.[MapperID]
WHERE	INS.[mapJobsID] = @intJobsID
AND		BAFFEC.OptionsID != '99'
AND		BAFFEC.ProductsID = '1'		
AND		INS.[IsSubscriber] = 1

-- Dependents
UPDATE	INS
SET		INS03_Maintenance_Type_Code = '001'
FROM 	DataOut834INS INS
		INNER JOIN DataOutSingleBAFFEmployees BAFFEM	
				ON 	BAFFEM.[mapJobsID] = INS.[mapJobsID]
				AND	BAFFEM.[PersonsMapperID] = INS.[PersonsMapperID]		
		INNER JOIN DataOutSingleBAFFEmployeeCoverage BAFFEC	
				ON 	BAFFEM.[mapJobsID] = BAFFEC.[mapJobsID]
				AND	BAFFEM.MapperID = BAFFEC.[MapperID]
		INNER JOIN DataOutSingleBAFFDependents BAFFDE 		
				ON 	BAFFEM.mapJobsID = BAFFDE.mapJobsID
				AND BAFFEM.PersonsMapperID = BAFFDE.PersonsMapperID
		INNER JOIN DataOutSingleBAFFDependentCoverage BAFFDC 	
				ON BAFFDE.mapJobsID = BAFFDC.mapJobsID
				AND BAFFDE.MapperID = BAFFDC.MapperID
				AND	BAFFEC.ProductsID = BAFFDC.ProductsID				
WHERE	INS.[mapJobsID] = @intJobsID
AND		BAFFDC.OptionsID != '99'
AND		BAFFDC.ProductsID = '1'		
AND		INS.[IsSubscriber] = 0



-- Per CG Set HD01 = 024 for EC records with ProductsID = 1 and OptionsID = 99
-- Subscribers
UPDATE	HD
SET		HD01_Maintenance_Type_Code = '024'
FROM 	DataOut834HD HD
		INNER JOIN DataOutSingleBAFFEmployees BAFFEM	
				ON 	BAFFEM.[mapJobsID] = HD.[mapJobsID]
				AND	BAFFEM.[PersonsMapperID] = HD.[PersonsMapperID]		
		INNER JOIN DataOutSingleBAFFEmployeeCoverage BAFFEC	
				ON 	BAFFEM.[mapJobsID] = BAFFEC.[mapJobsID]
				AND 	BAFFEM.MapperID = BAFFEC.[MapperID]
WHERE	HD.[mapJobsID] = @intJobsID
AND		BAFFEC.OptionsID = '99'
AND		BAFFEC.ProductsID = '1'
AND		HD.[IsSubscriber] = 1

-- Dependents
UPDATE	HD
SET		HD01_Maintenance_Type_Code = '024'
FROM 	DataOut834HD HD
		INNER JOIN DataOutSingleBAFFEmployees BAFFEM	
				ON 	BAFFEM.[mapJobsID] = HD.[mapJobsID]
				AND	BAFFEM.[PersonsMapperID] = HD.[PersonsMapperID]		
		INNER JOIN DataOutSingleBAFFEmployeeCoverage BAFFEC	
				ON 	BAFFEM.[mapJobsID] = BAFFEC.[mapJobsID]
				AND 	BAFFEM.MapperID = BAFFEC.[MapperID]
		INNER JOIN DataOutSingleBAFFDependents BAFFDE 		
				ON 	BAFFEM.mapJobsID = BAFFDE.mapJobsID
				AND BAFFEM.PersonsMapperID = BAFFDE.PersonsMapperID
		INNER JOIN DataOutSingleBAFFDependentCoverage BAFFDC 	
				ON BAFFDE.mapJobsID = BAFFDC.mapJobsID
				AND BAFFDE.MapperID = BAFFDC.MapperID
WHERE	HD.[mapJobsID] = @intJobsID
AND		BAFFDC.OptionsID = '99'
AND		BAFFDC.ProductsID = '1'
AND		HD.[IsSubscriber] = 0

-- Per CG Set HD01 = 030 for EC records with ProductsID = 1 and OptionsID != 99
-- Subscribers
UPDATE	HD
SET		HD01_Maintenance_Type_Code = '030'
FROM 	DataOut834HD HD
		INNER JOIN DataOutSingleBAFFEmployees BAFFEM	
				ON 	BAFFEM.[mapJobsID] = HD.[mapJobsID]
				AND	BAFFEM.[PersonsMapperID] = HD.[PersonsMapperID]		
		INNER JOIN DataOutSingleBAFFEmployeeCoverage BAFFEC	
				ON 	BAFFEM.[mapJobsID] = BAFFEC.[mapJobsID]
				AND 	BAFFEM.MapperID = BAFFEC.[MapperID]
WHERE	HD.[mapJobsID] = @intJobsID
AND		BAFFEC.OptionsID != '99'
AND		BAFFEC.ProductsID = '1'
AND		HD.[IsSubscriber] = 1

-- Dependents
UPDATE	HD
SET		HD01_Maintenance_Type_Code = '030'
FROM 	DataOut834HD HD
		INNER JOIN DataOutSingleBAFFEmployees BAFFEM	
				ON 	BAFFEM.[mapJobsID] = HD.[mapJobsID]
				AND	BAFFEM.[PersonsMapperID] = HD.[PersonsMapperID]		
		INNER JOIN DataOutSingleBAFFEmployeeCoverage BAFFEC	
				ON 	BAFFEM.[mapJobsID] = BAFFEC.[mapJobsID]
				AND 	BAFFEM.MapperID = BAFFEC.[MapperID]
		INNER JOIN DataOutSingleBAFFDependents BAFFDE 		
				ON 	BAFFEM.mapJobsID = BAFFDE.mapJobsID
				AND BAFFEM.PersonsMapperID = BAFFDE.PersonsMapperID
		INNER JOIN DataOutSingleBAFFDependentCoverage BAFFDC 	
				ON BAFFDE.mapJobsID = BAFFDC.mapJobsID
				AND BAFFDE.MapperID = BAFFDC.MapperID
WHERE	HD.[mapJobsID] = @intJobsID
AND		BAFFDC.OptionsID != '99'
AND		BAFFDC.ProductsID = '1'
AND		HD.[IsSubscriber] = 0


-- Show DTP 349 Date if the OptionsID = 99
UPDATE	DO
SET		[IncludeInFile] = 1,
		[DTP03_Date_Time_Period] = '20060331'
FROM	DataOut834DTP DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[DTP01_Date_Time_Qualifier] = '349'
AND		DO.[OptionBAFFCode] = '99'

UPDATE	DO
SET		[IncludeInFile] = 1,
		[DTP03_Date_Time_Period] = '20060201'
FROM	DataOut834DTP DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[DTP01_Date_Time_Qualifier] = '348'
AND		DO.[OptionBAFFCode] = '99'


-- Dont show and DTP349 if the Option is not 99
UPDATE	DO
SET		[IncludeInFile] = 141
FROM	DataOut834DTP DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[DTP01_Date_Time_Qualifier] = '349'
AND		DO.[OptionBAFFCode] != '99'



UPDATE	HD
SET		[IncludeInFile] = 1
FROM	DataOut834HD HD
		INNER JOIN DataOut834DTP DTP
										ON	DTP.[mapJobsID]		=	HD.[mapJobsID]
										AND	DTP.[MapperID]		=	HD.[MapperID]
WHERE	DTP.[mapJobsID] = @intJobsID
AND		DTP.[DTP01_Date_Time_Qualifier] = '349'
AND		DTP.[IncludeInFile] = 1
AND		DTP.[OptionBAFFCode] = '99'



UPDATE	LX
SET		[IncludeInFile] = 1
FROM	DataOut834LX LX
		INNER JOIN DataOut834DTP DTP
										ON	DTP.[mapJobsID]		=	LX.[mapJobsID]
										AND	DTP.[MapperID]		=	LX.[MapperID]
WHERE	DTP.[mapJobsID] = @intJobsID
AND		DTP.[DTP01_Date_Time_Qualifier] = '349'
AND		DTP.[IncludeInFile] = 1
AND		DTP.[OptionBAFFCode] = '99'



UPDATE	NM1
SET		[IncludeInFile] = 1
FROM	DataOut834NM1 NM1
		INNER JOIN DataOut834DTP DTP
										ON	DTP.[mapJobsID]		=	NM1.[mapJobsID]
										AND	DTP.[MapperID]		=	NM1.[MapperID]
WHERE	DTP.[mapJobsID] = @intJobsID
AND		DTP.[DTP01_Date_Time_Qualifier] = '349'
AND		DTP.[IncludeInFile] = 1
AND		DTP.[OptionBAFFCode] = '99'
AND		NM1.[mapSegmentID] = 53


/*
	Loop 2310, Provider Name Logic
*/

UPDATE	NM1
SET		[NM109_ID_Code] = BAFFEC.[ElectionTypeName]
FROM	DataOut834NM1 NM1
		INNER JOIN DataOutSingleBAFFEmployees BAFFEM
			ON	NM1.[mapJobsID] = BAFFEM.[mapJobsID]
			AND	NM1.[MapperID] = BAFFEM.[MapperID]
		INNER JOIN DataOutSingleBAFFEmployeeCoverage BAFFEC	
			ON BAFFEM.mapJobsID = BAFFEC.mapJobsID
			AND BAFFEM.MapperID = BAFFEC.MapperID
WHERE	NM1.[mapJobsID] = @intJobsID
AND		NM1.[mapSegmentID] = 53
AND		BAFFEC.[PCPName1] IS NOT NULL
AND 	BAFFEC.ProductsID = '1'
AND 	BAFFEC.OptionsID not in ('75','76')
AND		BAFFEM.OrgField2 = 'C'


UPDATE	NM1
SET		[NM109_ID_Code] = BAFFEC.[EventName]
FROM	DataOut834NM1 NM1
		INNER JOIN DataOutSingleBAFFEmployees BAFFEM
			ON	NM1.[mapJobsID] = BAFFEM.[mapJobsID]
			AND	NM1.[MapperID] = BAFFEM.[MapperID]
		INNER JOIN DataOutSingleBAFFEmployeeCoverage BAFFEC	
			ON BAFFEM.mapJobsID = BAFFEC.mapJobsID
			AND BAFFEM.MapperID = BAFFEC.MapperID
WHERE	NM1.[mapJobsID] = @intJobsID
AND		NM1.[mapSegmentID] = 53
AND		BAFFEC.[PCPName2] IS NOT NULL
AND		BAFFEC.[ElectionTypeName] IS NULL
AND 	BAFFEC.ProductsID = '1'
AND 	BAFFEC.OptionsID not in ('75','76')
AND		BAFFEM.OrgField2 = 'C'


-- If NM109 Code is NULL then make sure NM108 is also NULL or this will fail HIPAA Compliance
UPDATE	NM1
SET		[NM108_ID_Code_Qualifier] = NULL
FROM	DataOut834NM1 NM1
WHERE	NM1.[mapJobsID] = @intJobsID
AND		NM1.[mapSegmentID] = 53
AND		NM1.[NM109_ID_Code] IS NULL


-- Set Dependents NM109 to equal Subscribers
UPDATE	DEP
SET		[NM109_ID_Code] 			= EMP.[NM109_ID_Code],
		[NM108_ID_Code_Qualifier] 	= EMP.[NM108_ID_Code_Qualifier]
FROM	DataOut834NM1 DEP
		INNER JOIN DataOut834NM1 EMP
			ON	EMP.[mapJobsID] = DEP.[mapJobsID]
			AND	EMP.[PersonsMapperID] = DEP.[PersonsMapperID]
WHERE	DEP.[mapJobsID] = @intJobsID
AND		DEP.[mapSegmentID] = 53
AND		DEP.[IsSubscriber] = 0
AND		EMP.[IsSubscriber] = 1
AND		EMP.[mapSegmentID]  =53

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
						@varIEA02 = '000000001',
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
	--Get the SP Name from the SysObjects Table
	SELECT	@varSPName = Name
	FROM	SysObjects
	WHERE	ID = @@PROCID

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

GO

