CREATE PROCEDURE [STAGE].[sp_JobLogic_Plane_TMH_C01_834_CHP]
				(
				@intEmployersID 	as int, 
				@intJobsID 			as int,
				@intFileLoadLogID	as int,
				@intTestMode		as int,
				@intAuditMode		as int,
 		        @intTrackChanges  as int  
				)


AS

/******************************************************************
Purpose :   This Proc will do an 834 pull for PLANE City of South Bend To Anthem

Inputs  :   EmployersID,
			JobID,
			LoadLogID	
			TestModeFlag,
			AuditModeFlag
		
Returns :   None


History	:   Gopala					09/25/2008		Created

Notes:		

Sample:

DECLARE	@intEmployersID	int
DECLARE	@intJobsID		int

SET 	@intEmployersID	= 10002
SET		@intJobsID 		= 954

exec 	sp_JobLogic_Plane_TMH_C01_834_CHP @intEmployersID, @intJobsID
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

DECLARE @varStoredProc			varchar(200)
DECLARE @varLogMsg				varchar(200)

/*

DECLARE	@intFileLoadLogID		int


DECLARE	@intEmployersID 	as int, 
		@intJobsID 			as int,
		@intFileLoadLogID	as int,
		@intTestMode		as int
SELECT	@intEmployersID 	= 10006, 
		@intJobsID 			= 1241,
		@intFileLoadLogID	= -1,
		@intTestMode		= 1
*/

SET NOCOUNT ON

SET @varLogMsg = 'sp_834_GetInterchangeCtrlNumber'	

EXEC sp_834_GetInterchangeCtrlNumber 	@intEmployersID, 
										@intJobsID, 
										@varIsaID OUTPUT       
					
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END
	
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
		

/*******************************
		ISA
*******************************/
EXEC @numIsaRecordID = sp_834_InsertISA	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
					@varISA01 = '00', 
					@varISA02 = '          ', 
					@varISA03 = '00', 
					@varISA04 = '          ', 
					@varISA05 = '30', 
					@varISA06 = '010278678', 
					@varISA07 = 'ZZ', 
					@varISA08 = '591830622         ', 
					@varISA11 = 'U', 
					@varISA12 = '00401', 
					@varISA13 = @varIsaID, 
					@varISA14 = '0', 
					@varISA16 = '>'

--SET @varGsID = '100000001'
/************************
	GS
************************/
EXEC @numGsRecordID = sp_834_InsertGS	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
					@varGS01 = 'BE', 
					@varGS02 = '010278678', 
					@varGS03 = '591830622', 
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
						@varDTP03		= '20080101',
						@numIsaRecordID 	= @numIsaRecordID, 
						@numGsRecordID 		= @numGsRecordID, 
						@numStRecordID 		= @numStRecordID, 
						@numParentRecordID 	= @numStRecordID

/*******************
	1000 A - Sponsor Name
*******************/
EXEC sp_834_InsertN1_1000A_SponsorName	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
					'P5', 			--@varN101, 
					'Tallahassee Memorial Hospital', 		--@varN102, 
					'ZZ', 			--@varN103, 
					'591917016', 		--@varN104, 
					@numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID

										
/*******************
	1000 B - Payer Name
*******************/
EXEC sp_834_InsertN1_1000B_PayerName	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
					'IN', 			--@varN101, 
					'CHP',	--@varN102, 
					'FI',			--@varN103, 
					'591830622',		--@varN104, 
					@numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID

/*******************
	1000 C - TPA / Broker Name
*******************/
/*	
EXEC @num1000C = sp_834_InsertN1_1000C_TPABrokerName	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
					'TV',			--@varN101, 
					'Unum Campus',	--@varN102, 
					'FI',			--@varN103, 
					'010278678',		--@varN104, 
					@numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID
*/


/************************************************
	***************************************
		Pre-Dynamic Mapping Logic
	***************************************
************************************************/
DELETE DE
FROM	DataOutSingleBAFFDependents DE
WHERE	DE.[mapJobsID] = @intJobsID
AND	DE.[DependentRelationID] = 	6 --Others


/************************************************
	***************************************
		Insert the Dynamic Mapping Group 1
	***************************************
************************************************/
SET @varLogMsg = 'Dynamic Mapping'

EXEC sp_br_DynamicMapping	@intEmployersID, 
				@intJobsID, 
				@intFileLoadLogID, 
				1



-- Map HD05 for FAM
-- Set HD05 = 'FAM' Where HD05 = 'ESP' and DependentRelationID != '2'

UPDATE	HD
SET		HD.[CampuseeCoverageLevelsID] = DEP.[CampuseeCoverageLevelsID]
FROM	DataOut834HD HD
		INNER JOIN 	DataOut834HD DEP ON HD.[mapJobsID] 					=	DEP.[mapJobsID]
									AND HD.[PersonsMapperID]			=	DEP.[PersonsMapperID]
									AND	DEP.[IsSubscriber]  			= 	0
									AND DEP.[CampuseeCoverageLevelsID]	is not NULL
WHERE	HD.[mapJobsID] = @intJobsID
AND	HD.[IsSubscriber]  			= 	1

EXEC sp_dp_LogDataProcessorState @intJobsID, @intFileLoadLogID, 0, @varStoredProc, @varLogMsg					


/*************************************************************************
		834 Conversions
*************************************************************************/
SET @varLogMsg = '834 Conversions for Job'

	EXEC sp_834_Conversion		@intJobsID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END
EXEC sp_dp_LogDataProcessorState @intJobsID, @intFileLoadLogID, 0, @varStoredProc, @varLogMsg					


/*************************************************************************
	834 Field Conversions
*************************************************************************/
SET @varLogMsg = '834 Field Conversions'

	EXEC sp_834_FieldConversion	@intEmployersID, 
				@intJobsID


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intFileLoadLogID, 0, @varStoredProc, @varLogMsg					


/*************************************************************************
	834 Track Changes
*************************************************************************/
SET @varLogMsg = '834 Track Changes'	

--Track Changes
EXEC sp_TrackChanges_834_Standard	@intEmployersID, 
					@intJobsID,
					@intTestMode,
					@intFileLoadLogID,
					@intAuditMode
					
					

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END
EXEC sp_dp_LogDataProcessorState @intJobsID, @intFileLoadLogID, 0, @varStoredProc, @varLogMsg					


/*************************************************************************
	Post track changes Job Logic 
	(NOT STANDARD 834 Protocol!!!  DO NOT ADD CODE HERE UNLESS WE ARE DOING SPECIAL TC WORK)
*************************************************************************/

--Mark INS and HD records to conform with CG
-- Set INS03/04 to '024'/'07' on terminations
UPDATE 	INS
SET		INS.INS03_Maintenance_Type_Code = '024', INS.INS04_Maintain_Reason_Code = '07'
FROM	DataOUT834INS INS
		INNER JOIN DataOUT834HD HD
			ON	HD.[mapJobsID] = INS.[mapJobsID]
			AND HD.[MapperID] = INS.[MapperID]
WHERE INS.[mapJObsID] = @intJobsID  
AND  HD.[HD01_Maintenance_Type_Code] = '024'
  
-- Set DTP03 on 348s to old coverage begin date when coverage is terminated
UPDATE 	DTP
SET		DTP.DTP03_Date_Time_Period = '20060701'
FROM	DataOUT834DTP DTP
		INNER JOIN DataOUT834HD HD
			ON	HD.[mapJobsID] = DTP.[mapJobsID]
			AND HD.[MapperID] = DTP.[MapperID]
WHERE DTP.[mapJObsID] = @intJobsID
AND  DTP.DTP01_Date_Time_Qualifier = '348' 
AND  HD.[HD01_Maintenance_Type_Code] = '024'

-- Set INS04 to '28' whenever INS03 is '021' (new or continuation)
UPDATE 	INS
SET		INS.INS04_Maintain_Reason_Code = '28'
FROM	DataOUT834INS INS
WHERE INS.[mapJObsID] = @intJobsID  
AND  INS.[INS03_Maintenance_Type_Code] = '021'  

-- Set INS04 to 'AI' whenever INS03 is '001' (new or continuation)
UPDATE 	INS
SET		INS.INS04_Maintain_Reason_Code = 'AI'
FROM	DataOUT834INS INS
WHERE INS.[mapJObsID] = @intJobsID  
AND  INS.[INS03_Maintenance_Type_Code] = '001'  

-- Set HD01 to '021' whenever is is '030'
/*
UPDATE 	HD
SET		HD.[HD01_Maintenance_Type_Code] = '021'
FROM	DataOUT834HD HD
WHERE HD.[mapJObsID] = @intJobsID  
AND  HD.[HD01_Maintenance_Type_Code] = '030'
*/
--Mark INS to not show in file for those EEs with
--No coverage record in BAFF EC table

UPDATE 	INS
SET		IncludeInFile = 12
FROM	DataOUT834INS INS
		INNER JOIN DataOUT834NM1 NM1
			ON	NM1.[mapJobsID] = INS.[mapJobsID]
			AND NM1.[SubscriberMapperID] = INS.[SubscriberMapperID]
		INNER JOIN DataOutSingleBAFFEmployees BAFFEM
			ON 	BAFFEM.[mapJobsID] = INS.[mapJobsID]
			AND	REPLACE(BAFFEM.[SSN],'-','') = NM1.[NM109_ID_Code]
		LEFT JOIN DataOutSingleBAFFEmployeeCoverage BAFFEC
			ON	BAFFEM.[mapJobsID] = BAFFEC.[mapJobsID]
			AND	BAFFEM.[SSN]		= BAFFEC.[SSN]
			AND BAFFEC.ProductsID = '1'
WHERE INS.[mapJObsID] = @intJobsID  
AND  INS.[ActionFlag] = 'T'  
AND  (BAFFEC.[SSN] IS NULL OR BAFFEM.OrgDate1 IS NULL)  



 -- Remove entire Transaction from the file where INS.IncludeInFile = 12....  
 EXEC sp_834_ChangeIncludeInFileFlag @intEmployersID,  
      @intJobsID,  
      'DataOut834INS',  
      12  		
 
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intFileLoadLogID, 0, @varStoredProc, @varLogMsg

      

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
