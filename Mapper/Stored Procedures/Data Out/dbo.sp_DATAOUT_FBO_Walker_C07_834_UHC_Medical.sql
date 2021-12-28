create procedure stage.sp_DATAOUT_FBO_Walker_C07_834_UHC_Medical
								(
								@intEmployersID 	as int, 
								@intJobsID 			as int,
								@intFileLoadLogID	as int,
								@intTestMode		as int,
								@intAuditMode		as int
								)


AS


/******************************************************************
Purpose :	

Inputs  :   EmployersID, JobID
		
Returns :   None

History:    Nathan Johnson		04/21/2004

	    Nathan Johnson		04/30/2004	Modified
	    Changed @varIsaID to use sp_834_GetInterchangeCtrlNumber

	    Nathan Johnson		06/14/2004	Modified
	    Removed the code to set DTP 348 and 349 minimum dates, because 
	    we now do this through the registry.

	    Richard W Collins		06/22/2004	Modified
	    Added code to show N3,N4 for any dependents whose INS record
	    was shown
Notes:		

Sample:

DECLARE	@intEmployersID	int
DECLARE	@intJobsID		int

SET @intEmployersID	= 18
SET	@intJobsID = 231

exec 	sp_DATAOUT_FBO_Walker_C07_834_UHC_Medical @intEmployersID, @intJobsID
*******************************************************************/

DECLARE	@intError			int
DECLARE	@varMessage			varchar(255)
DECLARE	@varSPName			varchar(50)

DECLARE	@numIsaRecordID			numeric
DECLARE	@numGsRecordID			numeric
DECLARE	@numStRecordID			numeric
DECLARE	@num1000C			numeric

DECLARE	@varIsaID			varchar(15)
DECLARE	@varGsID			varchar(15)
DECLARE	@varStID			varchar(15)

DECLARE	@varBGN08			varchar(2)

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
			@varISA08 = '411289245', 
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
			@varGS03 = 'CES', 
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
			@varREF02 = 'WALKERF', 
			@numIsaRecordID = @numIsaRecordID, 
			@numGsRecordID = @numGsRecordID, 
			@numStRecordID = @numStRecordID, 
			@numParentRecordID = @numStRecordID						


/******************
	DTP - File Effective Date
******************/
/*
SET @varCurrentDate = CONVERT(varchar, GETDATE(), 112)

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
			'P5', 				--@varN101, 
			'Walker Ford Blue Oval', 	--@varN102, 
			'FI', 				--@varN103, 
			'12-4009001', 			--@varN104, 
			@numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID

										
/*******************
	1000 B - Payer Name
*******************/
EXEC sp_834_InsertN1_1000B_PayerName	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
			'IN', 				--@varN101, 
			'UNITED HEALTH GROUP',		--@varN102, 
			'FI',				--@varN103, 
			'41-1289245',			--@varN104, 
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


--Conversions
EXEC sp_834_Conversion		@intJobsID

EXEC sp_834_FieldConversion	@intEmployersID, @intJobsID




---------------------------------------------------------------------------------------
/* -- no longer used, done in registry....
UPDATE  DO
SET	DTP03_Date_Time_Period =  CONVERT(VARCHAR, 
						(dbo.mapMaxDate(CAST('6/1/2004' AS DATETIME), 
								CAST(DTP03_Date_Time_Period AS DATETIME))), 
						112)
FROM DataOut834DTP DO
WHERE mapJobsID = @intJobsID
and DTP01_Date_Time_Qualifier IN ('348', '349')
and DTP03_Date_Time_Period IS NOT NULL
and mapLoopID = 17 and mapSegmentID = 48
*/
-----------------------------------------------------------------------------------------





--Track Changes
EXEC sp_TrackChanges_834_Standard	@intEmployersID, 
					@intJobsID,
					@intTestMode,
					@intFileLoadLogID,
					@intAuditMode
						
/*  

  Show all Dependents Addresses regardless of whether or not they
  equal the subscriber.

  Richard Collins  - 6/22/2004


*/

-- Loop 2100A
-- N3
Update DataOut834N3 Set 
  DataOut834N3.IncludeInFile = 1
  Where DataOut834N3.RecordID In
  (
    SELECT DISTINCT DataOut834N3.RecordID
    FROM   DataOut834INS
    INNER JOIN DataOut834N3 ON DataOut834INS.PersonsID = DataOut834N3.PersonsID
    WHERE DataOut834INS.mapJobsID = @intJobsID
    AND  DataOut834INS.IncludeInFile = 1
    AND  DataOut834N3.IncludeInFile <> 1
    AND 
       (
        IsNull(DataOut834N3.N301_Address_Information,'') <> '' Or
        IsNull(DataOut834N3.N302_Address_Information,'') <> ''
	)
     
  )

-- Loop 2100A
-- N4
Update DataOut834N4 Set 
  IncludeInFile = 1
  Where RecordID In
  (
    SELECT DISTINCT DataOut834N4.RecordID
    FROM   DataOut834INS
    INNER JOIN DataOut834N4 ON DataOut834INS.PersonsID = DataOut834N4.PersonsID
    WHERE DataOut834INS.mapJobsID = @intJobsID
    AND  DataOut834INS.IncludeInFile = 1
    AND  DataOut834N4.IncludeInFile <> 1
    AND 
       (
        IsNull(N401_City_Name,'') <> '' Or
        IsNull(N402_State_Or_Prov_Code,'') <> '' Or
	IsNull(N403_Postal_Code,'') <> '' Or
        IsNull(N404_Country_Code,'') <> '' Or
        IsNull(N405_Location_Qualifier,'') <> '' Or
	IsNull(N406_Location_Identifier,'') <> '' 
	)
  )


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
