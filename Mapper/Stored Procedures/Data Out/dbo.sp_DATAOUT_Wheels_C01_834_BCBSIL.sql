create procedure stage.sp_DATAOUT_Wheels_C01_834_BCBSIL
				(
				@intEmployersID 	as int, 
				@intJobsID 			as int,
				@intFileLoadLogID	as int,
				@intTestMode		as int,
				@intAuditMode		as int
				)


AS


/******************************************************************
Purpose :   This procedure will do Wheels C01 834 BCBSIL Outbound job

Inputs  :   EmployersID,
	    JobID,
            LoadLogID	
            TestModeFlag,
	    AuditModeFlag
		
Returns :   None


History	:   	Richard W Collins	05/6/2004	Created

	    	Richard W Collins	6/8/2004	Modified
	    	Added code to update HD05 with Coverage Level Code
	    	per CG.  834 Conversions for job does not work with
		the join needed to dependents without adding multiple
		HD loops.

		Richard W Collins	08/19/2004	Modified
		Updated ISA06 to MIL008807A
		Updated GS02 to 008807		

		Richard W Collins	08/24/2004	Modified
		Updated Loop 1000C TPA/Broker Name, N104 with 010278678 (removed Hyphen)
		Per TD #818
	 			
Notes:		

Sample:

DECLARE	@intEmployersID	int
DECLARE	@intJobsID		int

SET 	@intEmployersID	= 22
SET	@intJobsID = 493

exec 	sp_DATAOUT_Wheels_C01_834_BCBSIL @intEmployersID, @intJobsID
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
SELECT	@intEmployersID 	= 22, 
		@intJobsID 			= 493,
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
				@varISA06 = 'MIL008807A', 
				@varISA07 = 'ZZ', 
				@varISA08 = 'G00621', 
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
					@varGS02 = '008807', 
					@varGS03 = 'G00621', 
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
						-- @varDTP03		= '20000101',
						@varDTP03		= @varCurrentDate,
						@numIsaRecordID 	= @numIsaRecordID, 
						@numGsRecordID 		= @numGsRecordID, 
						@numStRecordID 		= @numStRecordID, 
						@numParentRecordID 	= @numStRecordID

EXEC sp_834_InsertDTP_FileEffectiveDate		@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode,
						@varDTP01		= '382',
						-- @varDTP03		= '20000101',
						@varDTP03		= @varCurrentDate,
						@numIsaRecordID 	= @numIsaRecordID, 
						@numGsRecordID 		= @numGsRecordID, 
						@numStRecordID 		= @numStRecordID, 
						@numParentRecordID 	= @numStRecordID

/*******************
	1000 A - Sponsor Name
*******************/
EXEC sp_834_InsertN1_1000A_SponsorName	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
					'P5', 			--@varN101, 
					'Wheels Inc.', 		--@varN102, 
					'ZZ', 			--@varN103, 
					'362317083', 		--@varN104, 
					@numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID

										
/*******************
	1000 B - Payer Name
*******************/
EXEC sp_834_InsertN1_1000B_PayerName	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
					'IN', 			--@varN101, 
					'Health Care Service Corporation',	--@varN102, 
					'FI',			--@varN103, 
					'361236610',		--@varN104, 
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

/*
-- Set HD04 to null if not option 2 or 3
Update DataOut834HD Set HD04_Plan_Cvrg_Description = Null Where 
			HD04_Plan_Cvrg_Description Not In ('2','3')
			And mapJobsID = @intJobsID
			and mapFileLoadLogID = @intFileLoadLogID	
			and mapEmployersID = @intEmployersID
*/

/* Added on 6/8/2004 by RWC  */
/* To manaully set Coverage Level Code per CG */


-- Employee
Update DataOut834HD Set
HD05_Coverage_Level_Code = 'EMP'
Where HD05_Coverage_Level_Code ='1'
And mapjobsID = @intjobsID

-- Family
Update DataOut834HD Set
HD05_Coverage_Level_Code = 'FAM'
Where HD05_Coverage_Level_Code ='23'
And mapjobsID = @intjobsID

-- Employee + 1
-- Coverage level 15, DependentID 1,24,27

Update DataOut834HD Set
HD05_Coverage_Level_Code = 'E1D'
Where HD05_Coverage_Level_Code ='15'
And mapjobsID = @intjobsID
And PersonsID in
(
   Select BAFFEM.PersonsID
   FROM DataOutSingleBAFFEmployees BAFFEM
     INNER JOIN DataOutSingleBAFFDependents BAFFDE 		
         ON BAFFEM.mapJobsID = BAFFDE.mapJobsID
         AND BAFFEM.PersonsMapperID = BAFFDE.PersonsMapperID
       Where DependentRelationID in (1,24,27)
 )

-- Employee + Spouse
-- Coverage level 15, DependentID 2
Update DataOut834HD Set
HD05_Coverage_Level_Code = 'ESP'
Where HD05_Coverage_Level_Code ='15'
And mapjobsID = @intjobsID
And PersonsID in
(
       Select BAFFEM.PersonsID
       FROM DataOutSingleBAFFEmployees BAFFEM
         INNER JOIN DataOutSingleBAFFDependents BAFFDE 		
           ON BAFFEM.mapJobsID = BAFFDE.mapJobsID
           AND BAFFEM.PersonsMapperID = BAFFDE.PersonsMapperID
       Where DependentRelationID = 2
 )


/* End 6/8/2004 Changes  */


--Conversions
EXEC sp_834_Conversion		@intJobsID

EXEC sp_834_FieldConversion	@intEmployersID, 
				@intJobsID

/*

	Update enrollment transactions with a DTP349 to show only the following cases
	A. Terms
	B. Changes to the Opt-Out
	
	For changes to coverage, the enrollment transaction containing the DTP349 file for the old coverage will be 
	set to IncludeInFile = 119
	



-- SET INS Include In File flag
UPDATE		DataOut834INS
SET			IncludeInFile = 111
FROM 		DataOut834DTP DTP1
INNER JOIN 	DataOut834DTP DTP2 	ON  	DTP1.SubscriberMapperID = DTP2.SubscriberMapperID
								AND 	DTP1.mapJobsID = DTP2.mapJobsID
INNER JOIN 	DataOut834INS INS 	ON 		INS.SubscriberMapperID = DTP1.SubscriberMapperID
								AND		INS.mapJobsID = DTP1.mapJobsID
Where 		DTP1.mapJobsID = 493
AND 		DTP1.DTP01_Date_Time_Qualifier = '303'
AND			DTP2.DTP01_Date_Time_Qualifier = '349'
AND 		DTP1.IsSubscriber = 1
AND 		DTP2.IsSubscriber = 1
AND 		INS.IncludeInFile = 1



-- Remove entire Transaction from the file where INS.IncludeInFile = 111
EXEC sp_834_ChangeIncludeInFileFlag	@intEmployersID,
					@intJobsID,
					'DataOut834INS',
					111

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
