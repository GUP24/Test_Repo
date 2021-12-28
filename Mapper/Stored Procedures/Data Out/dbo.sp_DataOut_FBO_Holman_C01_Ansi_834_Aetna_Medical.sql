create procedure stage.sp_DataOut_FBO_Holman_C01_Ansi_834_Aetna_Medical
								(
								@intEmployersID 	as int, 
								@intJobsID 			as int,
								@intFileLoadLogID	as int,
								@intTestMode		as int,
								@intAuditMode		as int
								)


AS


/******************************************************************
Purpose :	This Proc will do a sp_DataOut_FBO_Holman_C01_Ansi_834_Aetna_Medical Pull

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Christopher Richards	??/??/????

History:	Thuy Bui			02/11/2004	
		Created

		Nathan Johnson			04/13/2004	
		Added logic for DTP 303 and 348.

		Nathan Johnson			04/30/2004	
		Changed @varIsaID to use sp_834_GetInterchangeCtrlNumber

		Richard Collins			05/06/2004
		Added code for HD04 Billingcode logic 
		
		Richard W Collins		06/08/2004
		Billing Code Logic Edited out
		
		Richard W Collins		02/16/2005
		Removed hyphen from TPA/Broker Name Identification Code (Loop 1000C, N104) per TD#3210
		
		Richard W Collins		04/04/2005
		Restored logic for Billing Code from 6/8/2004 per TD #3680
		
		
Notes:		

Sample:

DECLARE	@intEmployersID	int
DECLARE	@intJobsID		int

SET @intEmployersID		= 50
SET	@intJobsID 			= 471

exec 	sp_DataOut_FBO_Holman_C01_Ansi_834_Aetna_Medical @intEmployersID, @intJobsID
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
		@intJobsID 			= 	471,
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
										@varISA08 = '042064683', 
										@varISA11 = 'U', 
										@varISA12 = '00401', 
										@varISA13 = @varIsaID, 
										@varISA14 = '1', 
										@varISA16 = '>'

/************************
	GS
************************/
EXEC @numGsRecordID = sp_834_InsertGS	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
										@varGS01 = 'BE', 
										@varGS02 = '718535', 
										@varGS03 = 'HOLMAN', 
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
													@varREF02 = '0718535', 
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
										'HOLMAN ENTERPRISES', 		--@varN102, 
										'ZZ', 			--@varN103, 
										'210610247', 	--@varN104, 
										@numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID

										
/*******************
	1000 B - Payer Name
*******************/
EXEC sp_834_InsertN1_1000B_PayerName	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
										'IN', 			--@varN101, 
										'AETNA',		--@varN102, 
										'FI',			--@varN103, 
										'953402799',	--@varN104, 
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

/*******************************************************************************

  Code changes on 5/6/04 - Richard W Collins
  Added code to satisfy requirement:
   
  If Billing Code field is not populated, then use table to map the correct structure.  
  If Billing Code field is populated, then map the Billing Code value to HD04.

  -- Removed on 6/8/2004
  
  -- Restored on 4/4/2005 (TD #3680)
********************************************************************************/

-- Employee Coverage
UPDATE	DataOut834HD
SET		HD04_Plan_Cvrg_Description	= DO.BillingCode
FROM 	DataOutBAFFEmployeeCoverage DO
JOIN	DataOut834HD HD ON  	DO.MapperID	 	= HD.PersonsMapperID
						AND		DO.ProductsID	= HD.ProductBAFFCode
						AND		DO.OptionsID 	= HD.OptionBAFFCode
WHERE	DO.mapJobsID = @intjobsID
AND 	ISNULL(DO.BillingCode,'') <> ''



/*******************************************************************************

  Code change End on 5/6/04 - Richard W Collins

********************************************************************************/



-- DTP 303 and 348 should be the greatest of CoverageBeginDate, CoverageChangeDate,
-- and CoverageEndDate for any Subscriber or his Dependent.  DTP 349 should only be
-- sent for the members with actual CoverageEndDates.  Refer to the Dynamic Mapping,
-- I used the dbo.mapMax3Date to insert the greatest of these dates for each member
-- (on DTP 303 and 348), and here I am setting the value of DTP 303 and 348 to the 
-- greatest of all of these for each "family".
-- In any case, DTP should not be before the beginning of the current Plan Year.

DECLARE @PlanYearBegin VARCHAR(20)
SET @PlanYearBegin = CAST(DATEPART(yyyy, GETDATE()) AS VARCHAR) + '0101'

UPDATE DO
SET DTP03_Date_Time_Period = CONVERT(VARCHAR, dbo.mapMaxDate(a.NewValue, @PlanYearBegin), 112)
FROM DataOut834DTP DO
JOIN 	(
	SELECT SubscriberMapperID, 'NewValue' = MAX(ISNULL(DTP03_Date_Time_Period, ''))
	FROM DataOut834DTP
	WHERE mapJobsID = @intJobsID
	GROUP BY SubscriberMapperID
	)a 
ON a.SubscriberMapperID = DO.SubscriberMapperID
WHERE DO.mapJobsID = @intJobsID
AND DTP01_Date_Time_Qualifier IN ('303', '348')



-- Hard-coded logic for Steve Holman's (and his dependents') HD04 data
--UPDATE 	DO
--SET	HD04_Plan_Cvrg_Description  = '001+0718535+012+00088+01200+515'
--FROM	DataOut834HD DO
--WHERE	DO.mapJobsID = @intJobsID
--AND	DO.SubscriberMapperID = 'E3451436-9FB4-4F23-9D27-B256EFA911A0'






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
