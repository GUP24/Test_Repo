CREATE PROCEDURE stage.sp_DATAOUT_Ford_Blue_Oval_C06_834_BSCA_Medical
								(
								@intEmployersID 	as int, 
								@intJobsID 			as int,
								@intFileLoadLogID	as int,
								@intTestMode		as int,
								@intAuditMode		as int
								)


AS


/******************************************************************
Purpose :	This Proc will do a 834 Pull
			
			sp name and filename will be like 
				sp_DATAOUT_Ford_Blue_Oval_C06_834_BSCA_Medical
				
Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Christopher Richards	10/1/2003

History:	Christopher Richards	10/1/2003	Created
		Nathan Johnson		03/11/2004	Modified - There was some code copied over from a Brevard 
								   interface that I removed.

		Nathan Johnson		04/23/2004	Modified - Changed proc to call sp_834_GetInterchangeCtrlNumber
								   to to set @varIsaID.

		Richard Collins		02/07/2005	Modified - Reversed change on 4/23/2004 per Eric Vaughn
									since this code never moved to Production the interface was not adversely
									affected.  This is done to sync the DEV and Production stored procedures.
									
		Richard Collins		03/25/2005	Modified - Added code per TD #3593 to update DTP348 date to the LocationChangeDate
		
Notes:		

Sample:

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
DECLARE	@varISA08				varchar(20)
DECLARE	@varGS03				varchar(60)

DECLARE	@varCurrentDate			varchar(30)
DECLARE	@varFileEffectiveDate	varchar(30)

/*
DECLARE	@intEmployersID 	as int, 
		@intJobsID 			as int,
		@intFileLoadLogID	as int,
		@intTestMode		as int,
		@intAuditMode		as int
SELECT	@intEmployersID 	= 24, 
		@intJobsID 			= 357,
		@intFileLoadLogID	= -1,
		@intTestMode		= 0,
		@intAuditMode		= 0
*/


SET NOCOUNT ON

SET	@varIsaID = '100000001'

-- REMOVED by RWC 2/7/2005
--EXEC sp_834_GetInterchangeCtrlNumber 	@intEmployersID, 
--					@intJobsID, 
--					@varIsaID OUTPUT       


--SET 	@varIsaID = '1' + RIGHT(@varIsaID, 8)			--njohnson 4/23/2004
-- END RWC Mods 2/7/2005

SET	@varGsID = '100000001'
SET	@varStID = '100000001'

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
		



------------------------------------------------------------------------
/* njohnson 3/11/2004 - This is the code I removed....
SET NOCOUNT ON

SET	@varFileEffectiveDate = CONVERT(varchar,GETDATE(),112)

...................

SET @varISA08 = '042064683'
IF @intTestMode = 1
	SET @varISA08 = @varISA08 + 'T'
 
SET @varGS03 = ''
IF @intTestMode = 1
 	SET @varGS03 = 'BCBCC'
ELSE
 	IF @intTestMode = 0
		SET @varGS03 = 'Brevard Commissioners'
*/
------------------------------------------------------------------------		
		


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
	REF
*********************/

EXEC sp_834_InsertREF_TransactionSetPolicyNumber	@intEmployersID, @intJobsID, 
													@intFileLoadLogID, @intTestMode, 
													@varREF02 = '2021550', 
													@numIsaRecordID = @numIsaRecordID, 
													@numGsRecordID = @numGsRecordID, 
													@numStRecordID = @numStRecordID, 
													@numParentRecordID = @numStRecordID						

/******************
	DTP - File Effective Date
******************/
/*

EXEC sp_834_InsertDTP_FileEffectiveDate		@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode,
											@varDTP01			= '007',
											@varDTP03			= @varFileEffectiveDate,
											@numIsaRecordID = @numIsaRecordID, 
											@numGsRecordID = @numGsRecordID, 
											@numStRecordID = @numStRecordID, 
											@numParentRecordID = @numStRecordID
*/
/*******************
	1000 A - Sponsor Name
*******************/
EXEC sp_834_InsertN1_1000A_SponsorName	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
										'P5', 			--@varN101, 
										'Jim Burke Ford',	--@varN102, 
										'FI', 			--@varN103, 
										'593401738', 		--@varN104, 
										@numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID

										
/*******************
	1000 B - Payer Name
*******************/
EXEC sp_834_InsertN1_1000B_PayerName	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
										'IN', 			--@varN101, 
										'BLUE SHIELD',      		--@varN102, 
										'FI',			--@varN103, 
										'06-0300070',	--@varN104, 
										@numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID

/*******************
	1000 C - TPA / Broker Name
*******************/
EXEC @num1000C = sp_834_InsertN1_1000C_TPABrokerName	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
														'TV',					--@varN101, 
														'UNUMPROVIDENT CAMPUS',	--@varN102, 
														'FI',					--@varN103, 
														'01-0278678',			--@varN104, 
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


/*

	Richard W Collins	- 	3/25/2005
							
	Update DTP348 to LocationDateChange if this is greater than CoverageBeginDate

*/

UPDATE 	DO
SET 	DTP03_Date_Time_Period = CONVERT(VARCHAR, dbo.mapMaxDate(DO.DTP03_Date_Time_Period, BAFFEM.LocationChangeDate), 112)
FROM 	DataOut834DTP 				DO
JOIN 	DataOutSingleBAFFEmployees 	BAFFEM 
		ON BAFFEM.PersonsMapperID = DO.SubscriberMapperID
WHERE 	DO.mapJobsID = @intJobsID
AND 	DTP01_Date_Time_Qualifier ='348'


							
/***************************************/
/*** Update the Reporting Code ***/
/***************************************/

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
