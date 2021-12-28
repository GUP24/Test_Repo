CREATE PROCEDURE stage.sp_DATAOUT_Activision_C04_834_BCCA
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


History	:   Jason Carden		08/08/2005	Created
			Jason Carden		9/28/2005	Modified per TD#232
				CHANGED "@varISA13 = @varIsaID" and "@varIEA02 = @varIsaID" 
				FROM "@varISA13 = '100000001' " and "@varIEA02 = '100000001' "


Notes:		

Sample:

DECLARE	@intEmployersID	int
DECLARE	@intJobsID		int

SET @intEmployersID	= 957
SET	@intJobsID = 731

exec 	sp_DATAOUT_Activision_C04_834_BCCA @intEmployersID, @intJobsID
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
SET	@varGsID = '100000001'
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
					@varISA06 = 'FUNUM', 
					@varISA07 = '30', 
					@varISA08 = '940360524', 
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
					@varGS02 = 'FUNUM', 
					@varGS03 = '940360524', 
					@varGS06 = '100000001', 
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
							@varREF02 = '2022612', 
							@numIsaRecordID = @numIsaRecordID, 
							@numGsRecordID = @numGsRecordID, 
							@numStRecordID = @numStRecordID, 
							@numParentRecordID = @numStRecordID						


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
					'Activision', 		--@varN102, 
					'ZZ', 			--@varN103, 
					'942606438', 		--@varN104, 
					@numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID

										
/*******************
	1000 B - Payer Name
*******************/
EXEC sp_834_InsertN1_1000B_PayerName	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
					'IN', 			--@varN101, 
					'BLUE SHIELD',	--@varN102, 
					'FI',			--@varN103, 
					'060300070',		--@varN104, 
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

/* Coverage Level Custom Code per CG */

-- Employee
Update DataOut834HD Set
HD05_Coverage_Level_Code = 'EMP'
Where HD05_Coverage_Level_Code ='1'
And mapjobsID = @intjobsID

-- Family
Update DataOut834HD Set
HD05_Coverage_Level_Code = 'FAM'
Where HD05_Coverage_Level_Code ='25'
And mapjobsID = @intjobsID

-- Employee + 1
-- Coverage level 4, DependentID 1,8

Update DataOut834HD Set
HD05_Coverage_Level_Code = 'ECH'
Where HD05_Coverage_Level_Code ='4'
And mapjobsID = @intjobsID
And PersonsID in
(
   Select BAFFEM.PersonsID
   FROM DataOutSingleBAFFEmployees BAFFEM
     INNER JOIN DataOutSingleBAFFDependents BAFFDE 		
         ON BAFFEM.mapJobsID = BAFFDE.mapJobsID
         AND BAFFEM.PersonsMapperID = BAFFDE.PersonsMapperID
       Where DependentRelationID in (50,68,70,74)
 )

-- Employee + Spouse
-- Coverage level 4, DependentID 2
Update DataOut834HD Set
HD05_Coverage_Level_Code = 'ESP'
Where HD05_Coverage_Level_Code ='4'
And mapjobsID = @intjobsID
And PersonsID in
(
       Select BAFFEM.PersonsID
       FROM DataOutSingleBAFFEmployees BAFFEM
         INNER JOIN DataOutSingleBAFFDependents BAFFDE 		
           ON BAFFEM.mapJobsID = BAFFDE.mapJobsID
           AND BAFFEM.PersonsMapperID = BAFFDE.PersonsMapperID
       Where DependentRelationID IN (2, 8)
 )

--Conversions
EXEC sp_834_Conversion		@intJobsID

EXEC sp_834_FieldConversion	@intEmployersID, 
				@intJobsID
/*
	Update DTP03_Date_Time_Period (CoverageBeginDate)
	when N402_State_Or_Prov_Code (State) changes
*/
-- Employee

UPDATE DODTP
SET DTP03_Date_Time_Period = convert(varchar, cast(BAFFEC.DataChangeDate as datetime), 112)
from DataOut834HD DOHD
inner join DataOut834N4 DON4 ON DOHD.mapJobsID = DON4.mapJobsID
inner join ArchiveDataOut834N4 ADON4 ON DON4.mapJobsID = ADON4.mapJobsID
		AND DON4.mapperID = ADON4.mapperID
		AND ISNULL(DON4.N402_State_Or_Prov_Code,'') != ISNULL(ADON4.N402_State_Or_Prov_Code,'')
inner join DataOutSingleBAFFEmployeeCoverage BAFFEC ON DOHD.mapJobsID = BAFFEC.mapJobsID
		AND DOHD.mapperID = BAFFEC.mapperID
		AND BAFFEC.ProductsID = '1'
inner join DataOut834DTP DODTP ON DODTP.mapJobsID = BAFFEC.mapJobsID
		AND DODTP.mapperID = BAFFEC.mapperID
		AND DODTP.DTP01_Date_Time_Qualifier = '348'
WHERE DOHD.mapJobsID = @intJobsID


-- Dependent

UPDATE DODTP
SET DTP03_Date_Time_Period = convert(varchar, cast(BAFFDC.DataChangeDate as datetime), 112)
from DataOut834HD DOHD
inner join DataOut834N4 DON4 ON DOHD.mapJobsID = DON4.mapJobsID
inner join ArchiveDataOut834N4 ADON4 ON DON4.mapJobsID = ADON4.mapJobsID
		AND DON4.mapperID = ADON4.mapperID
		AND ISNULL(DON4.N402_State_Or_Prov_Code,'') != ISNULL(ADON4.N402_State_Or_Prov_Code,'')
inner join DataOutSingleBAFFDependentCoverage BAFFDC ON DOHD.mapJobsID = BAFFDC.mapJobsID
		AND DOHD.mapperID = BAFFDC.mapperID
		AND BAFFDC.ProductsID = '1'
inner join DataOut834DTP DODTP ON DODTP.mapJobsID = BAFFDC.mapJobsID
		AND DODTP.mapperID = BAFFDC.mapperID
		AND DODTP.DTP01_Date_Time_Qualifier = '348'
WHERE DOHD.mapJobsID = @intJobsID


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
