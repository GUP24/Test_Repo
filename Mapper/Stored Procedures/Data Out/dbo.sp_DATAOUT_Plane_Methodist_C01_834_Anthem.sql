   
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_DATAOUT_Plane_Methodist_C01_834_Anthem]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_DATAOUT_Plane_Methodist_C01_834_Anthem]
GO



CREATE PROCEDURE [dbo].[sp_DATAOUT_Plane_Methodist_C01_834_Anthem]
				(
				@intEmployersID 	as int, 
				@intJobsID 			as int,
				@intFileLoadLogID	as int,
				@intTestMode		as int,
				@intAuditMode		as int
				)


AS

/******************************************************************
Purpose :   This Proc will do an 834 pull for PLANE Methodist Gary To Anthem BCBS

Inputs  :   EmployersID,
			JobID,
			LoadLogID	
			TestModeFlag,
			AuditModeFlag
		
Returns :   None


History	:   Gopala					11/16/2006		Created
			Gopala					12/07/2006		Updated
					GS06 = FileLoadLogID for unique number TD #1746

Notes:		

Sample:

DECLARE	@intEmployersID	int
DECLARE	@intJobsID		int

SET 	@intEmployersID	= 10002
SET		@intJobsID 		= 975

exec 	sp_DATAOUT_Plane_Methodist_C01_834_Anthem @intEmployersID, @intJobsID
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
SELECT	@intEmployersID 	= 10002, 
		@intJobsID 			= 975,
		@intFileLoadLogID	= -1,
		@intTestMode		= 1
*/

SET NOCOUNT ON

EXEC sp_834_GetInterchangeCtrlNumber 	@intEmployersID, 
					@intJobsID, 
					@varIsaID OUTPUT       
					
--TD #1746
--SET	@varGsID = '1'
SET	@varGsID = cast(@intFileLoadLogID as varchar)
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
					@varISA06 = 'MW04185E', 
					@varISA07 = 'ZZ', 
					@varISA08 = 'ANTHEM', 
					@varISA11 = 'U', 
					@varISA12 = '00401', 
					@varISA13 = @varIsaID, 
					@varISA14 = '0', 
					@varISA16 = '/'

--SET @varGsID = '100000001'
/************************
	GS
************************/
EXEC @numGsRecordID = sp_834_InsertGS	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
					@varGS01 = 'BE', 
					@varGS02 = 'MW04185E', 
					@varGS03 = 'FACETS', 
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
						@varDTP03		= '20080401',
						@numIsaRecordID 	= @numIsaRecordID, 
						@numGsRecordID 		= @numGsRecordID, 
						@numStRecordID 		= @numStRecordID, 
						@numParentRecordID 	= @numStRecordID

/*******************
	1000 A - Sponsor Name
*******************/
EXEC sp_834_InsertN1_1000A_SponsorName	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
					'P5', 			--@varN101, 
					'Methodist Hospital of Gary Indiana', 		--@varN102, 
					'ZZ', 			--@varN103, 
					'35-0868133', 		--@varN104, 
					@numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID

										
/*******************
	1000 B - Payer Name
*******************/
EXEC sp_834_InsertN1_1000B_PayerName	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
					'IN', 			--@varN101, 
					'ANTHEM',	--@varN102, 
					'FI',			--@varN103, 
					'35-2145715',		--@varN104, 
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


/*********************************************
	Logic for HD04 - Plan Coverage Description
**********************************************/

UPDATE DO
SET HD04_Plan_Cvrg_Description = 'Dental 1'
FROM dataout834HD DO 
		INNER JOIN  DataOutSingleBAFFEmployees BAFFEM 
				ON	DO.MapJobsID = BAFFEM.mapJobsID
				AND	DO.PersonsID = BAFFEM.PersonsID
		INNER JOIN DataOutSingleBAFFEmployeeCoverage BAFFEC	
				ON BAFFEM.mapJobsID = BAFFEC.mapJobsID
				AND BAFFEM.PersonsID = BAFFEC.PersonsID
				AND 	BAFFEC.ProductsID in ('2') 
				AND 	BAFFEC.OptionsID in ('1','2')
		INNER JOIN  DataOutSingleBAFFEmployees BAFFEM1
				ON	DO.MapJobsID = BAFFEM1.mapJobsID
				AND	DO.PersonsID = BAFFEM1.PersonsID
		INNER JOIN DataOutSingleBAFFEmployeeCoverage BAFFEC1	
				ON BAFFEM1.mapJobsID = BAFFEC1.mapJobsID
				AND BAFFEM1.PersonsID = BAFFEC1.PersonsID
				AND 	BAFFEC1.ProductsID in ('1') 
				AND 	BAFFEC1.OptionsID in ('1','2','3','4')
WHERE DO.mapjobsid = @intJobsID
AND DO.HD01_Maintenance_Type_Code = '021'
AND DO.mapSegmentID = 47
AND DO.HD03_Insurance_Line_Code = 'DEN'

UPDATE DO
SET HD04_Plan_Cvrg_Description = 'Dental 2'
FROM dataout834HD DO 
		INNER JOIN  DataOutSingleBAFFEmployees BAFFEM 
				ON	DO.MapJobsID = BAFFEM.mapJobsID
				AND	DO.PersonsID = BAFFEM.PersonsID
		INNER JOIN DataOutSingleBAFFEmployeeCoverage BAFFEC	
				ON BAFFEM.mapJobsID = BAFFEC.mapJobsID
				AND BAFFEM.PersonsID = BAFFEC.PersonsID
				AND 	BAFFEC.ProductsID in ('2') 
				AND 	BAFFEC.OptionsID in ('1','2')
		INNER JOIN  DataOutSingleBAFFEmployees BAFFEM1
				ON	DO.MapJobsID = BAFFEM1.mapJobsID
				AND	DO.PersonsID = BAFFEM1.PersonsID
		INNER JOIN DataOutSingleBAFFEmployeeCoverage BAFFEC1	
				ON BAFFEM1.mapJobsID = BAFFEC1.mapJobsID
				AND BAFFEM1.PersonsID = BAFFEC1.PersonsID
				AND 	BAFFEC1.ProductsID in ('1') 
				AND 	BAFFEC1.OptionsID in ('98','99')
WHERE DO.mapjobsid = @intJobsID
--AND DO.HD01_Maintenance_Type_Code = '021'
AND DO.mapSegmentID = 47
AND DO.HD03_Insurance_Line_Code = 'DEN'

UPDATE DO
SET HD04_Plan_Cvrg_Description = 'Vision 1'
FROM dataout834HD DO 
		INNER JOIN  DataOutSingleBAFFEmployees BAFFEM 
				ON	DO.MapJobsID = BAFFEM.mapJobsID
				AND	DO.PersonsID = BAFFEM.PersonsID
		INNER JOIN DataOutSingleBAFFEmployeeCoverage BAFFEC	
				ON BAFFEM.mapJobsID = BAFFEC.mapJobsID
				AND BAFFEM.PersonsID = BAFFEC.PersonsID
				AND 	BAFFEC.ProductsID in ('3') 
				AND 	BAFFEC.OptionsID in ('1')
		INNER JOIN  DataOutSingleBAFFEmployees BAFFEM1
				ON	DO.MapJobsID = BAFFEM1.mapJobsID
				AND	DO.PersonsID = BAFFEM1.PersonsID
		INNER JOIN DataOutSingleBAFFEmployeeCoverage BAFFEC1	
				ON BAFFEM1.mapJobsID = BAFFEC1.mapJobsID
				AND BAFFEM1.PersonsID = BAFFEC1.PersonsID
				AND 	BAFFEC1.ProductsID in ('1') 
				AND 	BAFFEC1.OptionsID in ('1','2','3','4')
WHERE DO.mapjobsid = @intJobsID
--AND DO.HD01_Maintenance_Type_Code = '021'
AND DO.mapSegmentID = 47
AND DO.HD03_Insurance_Line_Code = 'VIS'

UPDATE DO
SET HD04_Plan_Cvrg_Description = 'Vision 2'
FROM dataout834HD DO 
		INNER JOIN  DataOutSingleBAFFEmployees BAFFEM 
				ON	DO.MapJobsID = BAFFEM.mapJobsID
				AND	DO.PersonsID = BAFFEM.PersonsID
		INNER JOIN DataOutSingleBAFFEmployeeCoverage BAFFEC	
				ON BAFFEM.mapJobsID = BAFFEC.mapJobsID
				AND BAFFEM.PersonsID = BAFFEC.PersonsID
				AND 	BAFFEC.ProductsID in ('3') 
				AND 	BAFFEC.OptionsID in ('1')
		INNER JOIN  DataOutSingleBAFFEmployees BAFFEM1
				ON	DO.MapJobsID = BAFFEM1.mapJobsID
				AND	DO.PersonsID = BAFFEM1.PersonsID
		INNER JOIN DataOutSingleBAFFEmployeeCoverage BAFFEC1	
				ON BAFFEM1.mapJobsID = BAFFEC1.mapJobsID
				AND BAFFEM1.PersonsID = BAFFEC1.PersonsID
				AND 	BAFFEC1.ProductsID in ('1') 
				AND 	BAFFEC1.OptionsID in ('98','99')
WHERE DO.mapjobsid = @intJobsID
--AND DO.HD01_Maintenance_Type_Code = '021'
AND DO.mapSegmentID = 47
AND DO.HD03_Insurance_Line_Code = 'VIS'
/************************/

/************************/
--Track Changes
EXEC sp_TrackChanges_834_Standard	@intEmployersID, 
					@intJobsID,
					@intTestMode,
					@intFileLoadLogID,
					@intAuditMode

/*********************************************
	Logic for DTP348 - Benefit Begin Date
**********************************************/

UPDATE DO
SET DTP03_Date_Time_Period = '20080101'
FROM dataout834DTP DO 
		INNER JOIN dataout834DTP DO1	
				ON  DO1.mapJobsID 	= DO.mapJobsID
				AND DO1.PersonsID 	= DO.PersonsID
				AND DO1.PersonsID 	= DO.PersonsID
				AND DO1.ProductBAFFCode 	= DO.ProductBAFFCode
				AND DO1.OptionBAFFCode 	= DO.OptionBAFFCode
				AND DO1.DTP01_Date_Time_Qualifier = '349'
				AND DO1.DTP03_Date_Time_Period IS NOT NULL
				AND DO1.IncludeInFile = 1
WHERE DO.mapjobsid = @intJobsID
AND DO.mapSegmentID = 48
AND DO.DTP01_Date_Time_Qualifier = '348'

/*********************************************
	Logic for DTP349 - Benefit End Date
**********************************************/

UPDATE DO
SET DTP03_Date_Time_Period = '20080331'
FROM dataout834DTP DO 
		INNER JOIN dataout834DTP DO1	
				ON  DO1.mapJobsID 	= DO.mapJobsID
				AND DO1.PersonsID 	= DO.PersonsID
				AND DO1.PersonsID 	= DO.PersonsID
				AND DO1.ProductBAFFCode 	= DO.ProductBAFFCode
				AND DO1.OptionBAFFCode 	= DO.OptionBAFFCode
				AND DO1.DTP01_Date_Time_Qualifier = '349'
				AND DO1.DTP03_Date_Time_Period IS NOT NULL
				AND DO1.IncludeInFile = 1
WHERE DO.mapjobsid = @intJobsID
AND DO.mapSegmentID = 48
AND DO.DTP01_Date_Time_Qualifier = '349'

/*********************************************
	Logic for HD01 - Maintenence Type Code
**********************************************/

UPDATE DO
SET HD01_Maintenance_Type_Code = '024',
	HD04_Plan_Cvrg_Description = ADO.HD04_Plan_Cvrg_Description,
	HD05_Coverage_Level_Code = ADO.HD05_Coverage_Level_Code
FROM dataout834HD DO 
		INNER JOIN Archivedataout834HD ADO	
				ON  ADO.mapJobsID 	= DO.mapJobsID
				AND ADO.MapperID 	= DO.MapperID
				AND ADO.ProductBAFFCode 	= DO.ProductBAFFCode
				AND	ADO.OptionBAFFCode NOT IN ('98', '99')
WHERE DO.mapjobsid = @intJobsID
AND DO.mapSegmentID = 47
AND	DO.OptionBAFFCode IN ('98', '99')

/*********************************************
	Logic for INS03 - Maintenence Type Code
**********************************************/

UPDATE DO
SET INS03_Maintenance_Type_Code = '001'
FROM dataout834INS DO 
		INNER JOIN Archivedataout834INS ADO	
				ON  ADO.mapJobsID 	= DO.mapJobsID
				AND ADO.MapperID 	= DO.MapperID
				AND ADO.ProductBAFFCode 	= DO.ProductBAFFCode
				AND	ADO.OptionBAFFCode NOT IN ('98', '99')
WHERE DO.mapjobsid = @intJobsID
AND DO.mapSegmentID = 9
AND	DO.OptionBAFFCode IN ('98', '99')		

/*********************************************
	If no coverage records exist (HD), then 
	do not include the person.
**********************************************/

UPDATE DO
SET IncludeInFile = 12
FROM dataout834NM1 DO 
		LEFT JOIN dataout834HD ADO	
				ON  ADO.mapJobsID 	= DO.mapJobsID
				AND ADO.MapperID 	= DO.MapperID
WHERE DO.mapjobsid = @intJobsID
AND DO.mapSegmentID = 15
AND ADO.MapperID is NULL

 -- Remove entire Transaction from the file where INS.IncludeInFile = 12....  
 EXEC sp_834_ChangeIncludeInFileFlag @intEmployersID,  
      @intJobsID,  
      'DataOut834NM1',  
      12  		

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

