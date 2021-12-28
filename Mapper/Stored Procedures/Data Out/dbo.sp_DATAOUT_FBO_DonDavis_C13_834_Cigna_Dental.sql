create procedure stage.sp_DATAOUT_FBO_DonDavis_C13_834_Cigna_Dental
				(
				@intEmployersID 	as int, 
				@intJobsID 		as int,
				@intFileLoadLogID	as int,
				@intTestMode		as int,
				@intAuditMode		as int
				)


AS


/******************************************************************
Inputs  :   EmployersID,
			JobID,
			LoadLogID	
			TestModeFlag,
			AuditModeFlag
		
Returns :   None


History	:   Nathan Johnson		02/24/2005		Created

			Richard W Collins	03/10/2005		Modified
			Modified Loop 1000A, N103 and Loop 1000B, N104 per
			updated CG
			
			Richard W Collins	06/21/2005		Modified
			Per TD#4235 modified the DTP348 to use greatest of all
			DataChangeDate and LocationChangeDate
			
			Richard W Collins	08/30/2005		Modified
			Per TD #4658 	If the DTP349 is present AND the DTP348 > DTP349 then set DTP348 = DTP349
			
			Richard W Collins	09/07/2005		Modified
			Per TD#4235 modified the DTP348 to use greatest of all
			LocationChangeDate and CoverageChangeDate (Changed in MCC, noted here in the stored procedure comments)
			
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
DECLARE	@intEmployersID 		as int, 
		@intJobsID 		as int,
		@intFileLoadLogID	as int,
		@intTestMode		as int
SELECT	@intEmployersID 		= 24, 
		@intJobsID 		= 357,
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
					@varISA06 = '010278678', 
					@varISA07 = '20', 
					@varISA08 = '029053964', 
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
					@varGS02 = '752312443', 
					@varGS03 = '029053964', 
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
DECLARE @varCurrentDate varchar(8)
SET @varCurrentDate = CONVERT(varchar, GETDATE(), 112)

EXEC sp_834_InsertDTP_FileEffectiveDate		@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode,
						@varDTP01		= '007',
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
					'DON DAVIS', 		--@varN102, 
					'ZZ', 			--@varN103, 
					'752312443', 		--@varN104, 
					@numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID

										
/*******************
	1000 B - Payer Name
*******************/
EXEC sp_834_InsertN1_1000B_PayerName	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
					'IN', 			--@varN101, 
					'CIGNA',		--@varN102, 
					'FI',			--@varN103, 
					'060303370',		--@varN104, 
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



 --Conversions
EXEC sp_834_Conversion		@intJobsID

-- sp_834_FieldConversion
EXEC sp_834_FieldConversion	@intEmployersID, 
				@intJobsID
				
/****************************************************************************************

	Richard W Collins		6/21/2005		
	
	Per TD #4235 DTP348 should be the greatest of DataChangeDate (Dental Coverage) and 
 	LocationChangeDate for any Subscriber or his Dependent.  
 	
	Used the dbo.mapMaxDate to insert the greatest of these dates for each member
	on DTP348. Below the greatest value of DTP348 to the all of these for each "family"
	
*****************************************************************************************/	


UPDATE DO
SET DTP03_Date_Time_Period = CONVERT(VARCHAR, a.NewValue, 112)
FROM DataOut834DTP DO
JOIN 	(
	SELECT SubscriberMapperID, 'NewValue' = MAX(ISNULL(Cast(DTP03_Date_Time_Period as datetime), ''))
	FROM DataOut834DTP
	WHERE mapJobsID = @intJobsID
	AND	 DTP01_Date_Time_Qualifier = '348'
	GROUP BY SubscriberMapperID
	)a 
ON a.SubscriberMapperID = DO.SubscriberMapperID
WHERE DO.mapJobsID = @intJobsID
AND DTP01_Date_Time_Qualifier IN ('348')

/****************************************************************************************
	Richard W Collins		08/30/2005

	Per TD #4658 	If the DTP349 is present AND the DTP348 > DTP349 then set DTP348 = DTP349
*****************************************************************************************/

UPDATE 	DO1
SET		DO1.[DTP03_Date_Time_Period] = DO2.[DTP03_Date_Time_Period]
FROM	DataOut834DTP 				DO1
		INNER JOIN	DataOut834DTP 	DO2 ON 	DO1.[mapJobsID] = 	DO2.[mapJobsID]
										AND DO1.[MapperID]	=	DO2.[MapperID]
										AND	Cast(DO1.[DTP03_Date_Time_Period] as datetime) > Cast(DO2.[DTP03_Date_Time_Period] as datetime)
WHERE	DO1.[mapJobsID] = @intJobsID
AND 	DO1.[DTP01_Date_Time_Qualifier] = '348'
AND		DO2.[DTP01_Date_Time_Qualifier]	= '349'
AND		DO1.[IncludeInFile]	= 1
AND		DO2.[IncludeInFile]	= 1
				
				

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
