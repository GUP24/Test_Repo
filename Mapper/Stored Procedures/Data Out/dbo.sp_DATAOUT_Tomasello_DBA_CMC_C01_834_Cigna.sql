   
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_DATAOUT_Tomasello_DBA_CMC_C01_834_Cigna]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_DATAOUT_Tomasello_DBA_CMC_C01_834_Cigna]
GO



CREATE PROCEDURE [dbo].[sp_DATAOUT_Tomasello_DBA_CMC_C01_834_Cigna]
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


History	:   Thuy Bui		02/27/2006	Created

Notes:		Thuy Bui		04/24/2006	REF02_Reference_Ident is left justified & space fill up to 6 char length.

Sample:

DECLARE	@intEmployersID	int
DECLARE	@intJobsID		int

SET @intEmployersID		= 85
SET	@intJobsID 			= 855

exec 	sp_Interface_Sapient_P02_SemiMonthly_Payroll @intEmployersID, @intJobsID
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
		
SELECT	@intEmployersID 	= 85, 
		@intJobsID 			= 855,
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
	IF @intAuditMode = 0 SET @varBGN08 = '2'
		

/*************************************************************************
CLEAR MAP ERROR'S TABLE and other DataOut Tables
*************************************************************************/
EXEC sp_br_DeleteTablesForJob	@intEmployersID, 
								@intJobsID


/*******************************
		ISA
*******************************/
EXEC @numIsaRecordID = 	sp_834_InsertISA	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
						@varISA01 = '00', 
						@varISA02 = '', 
						@varISA03 = '00', 
						@varISA04 = '', 
						@varISA05 = '30', 
						@varISA06 = '592973570', 
						@varISA07 = '20', 
						@varISA08 = '029053964', 
						@varISA11 = 'U', 
						@varISA12 = '00401', 
						@varISA13 = @varIsaID, 
						@varISA14 = '1', 
						@varISA16 = '>'
					

/************************
	GS
************************/
EXEC @numGsRecordID = 	sp_834_InsertGS	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
						@varGS01 = 'BE', 
						@varGS02 = '592973570', 
						@varGS03 = '029053964', 
						@varGS06 = @varGsID, 
						@varGS07 = 'X', 
						@varGS08 = '004010X095A1', 
						@numIsaRecordID = @numIsaRecordID, 
						@numParentRecordID = @numIsaRecordID


/***********************
	ST
***********************/
EXEC @numStRecordID = 	sp_834_InsertST	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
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
/*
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
*/


/*******************
	1000 A - Sponsor Name
*******************/
EXEC sp_834_InsertN1_1000A_SponsorName	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
										'P5', 			--@varN101, 
										'Tomassello and Associates dba CMC', 		--@varN102, 
										'ZZ', 			--@varN103, 
										'592973570', 		--@varN104, 
										@numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID

										
/*******************
	1000 B - Payer Name
*******************/
EXEC sp_834_InsertN1_1000B_PayerName	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
										'IN', 			--@varN101, 
										'CIGNA',	--@varN102, 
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


EXEC sp_834_FieldConversion	@intEmployersID, 
							@intJobsID


/************************************************
		PolicyNumber conversion
************************************************/
UPDATE	DO
SET		[REF02_Reference_Ident]	=	
			CASE
				WHEN DO.[OptionBAFFCode] = '1' THEN 'OAPOS'
				WHEN DO.[OptionBAFFCode] = '2' THEN 'OANET'
				WHEN DO.[OptionBAFFCode] = '3' THEN 'TXPOS'
				WHEN DO.[OptionBAFFCode] = '4' THEN 'OAP'
				ELSE NULL
			END
FROM	DataOut834REF AS DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		DO.[IsSubscriber] = 1
AND		DO.[mapSegmentID] = 50


UPDATE	DO
SET		[REF02_Reference_Ident]	=	
			CASE
				WHEN EM.[ClassID] IN ('1', '3') AND EM.[State] != 'TX' 	THEN '3316560' + '10001 ' + DO.[REF02_Reference_Ident]
				WHEN EM.[ClassID] IN ('2', '5') AND EM.[State] != 'TX' 	THEN '3316560' + '10002 ' + DO.[REF02_Reference_Ident]
				WHEN EM.[ClassID] IN ('1', '3') AND EM.[State] = 'TX' 	THEN '3316560' + '20001 ' + DO.[REF02_Reference_Ident]
				WHEN EM.[ClassID] IN ('2', '5') AND EM.[State] = 'TX' 	THEN '3316560' + '20002 ' + DO.[REF02_Reference_Ident]
				ELSE NULL
			END
FROM	DataOut834REF AS DO
		INNER JOIN DataOutSingleBAFFEmployees AS EM	ON	EM.[mapJobsID]	=	DO.[mapJobsID]
													AND	EM.[MapperID]	=	DO.[MapperID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		DO.[IsSubscriber] = 1
AND		DO.[mapSegmentID] = 50


UPDATE	DOD
SET		[REF02_Reference_Ident]	=	DOS.[REF02_Reference_Ident]
FROM	DataOut834REF AS DOD
		INNER JOIN DataOut834REF AS DOS	ON	DOS.[mapJobsID]			=	DOD.[mapJobsID]
										AND	DOS.[PersonsMapperID]	=	DOD.[PersonsMapperID]
										AND	DOS.[ErrorFlag] IS NULL
										AND	DOS.[IsSubscriber] = 1
										AND	DOS.[mapSegmentID] = 50
WHERE	DOD.[mapJobsID] = @intJobsID
AND		DOD.[ErrorFlag] IS NULL
AND		DOD.[IsSubscriber] = 0
AND		DOD.[mapSegmentID] = 50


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

