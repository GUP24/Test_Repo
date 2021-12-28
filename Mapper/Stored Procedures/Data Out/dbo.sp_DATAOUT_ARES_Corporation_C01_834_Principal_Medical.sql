create procedure stage.sp_DATAOUT_ARES_Corporation_C01_834_Principal_Medical
				(
				@intEmployersID 	as int, 
				@intJobsID 			as int,
				@intFileLoadLogID	as int,
				@intTestMode		as int,
				@intAuditMode		as int
				)


AS


/******************************************************************
Purpose :   This Proc will do an 834 pull to Principal Medical for ARES Corporation

Inputs  :   EmployersID,
			JobID,
			LoadLogID	
			TestModeFlag,
			AuditModeFlag
		
Returns :   None


History	:   Richard W Collins		05/16/2005	Created

			Richard W Collins		06/14/2005	Modified
			Updated per TD #4183 to set default HD04 based on state
			
			Richard W Collins		06/21/2005	Modified
			Updated per TD #4238 to remove period (.) commas (,) and apostrophes (')
			from Name and Address fields.
			
			Jason V Carden			10/21/2005
			Per TD #324 Replaced BR(s) with UPDATE statements.  Added '-' and '`'.
			
			

Notes:		

Sample:

DECLARE		@intEmployersID	int
DECLARE		@intJobsID		int

SET 		@intEmployersID	= 72
SET			@intJobsID		= 691

exec 		sp_DATAOUT_ARES_Corporation_C01_834_Principal_Medical @intEmployersID, @intJobsID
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
SELECT	@intEmployersID 	= 72, 
		@intJobsID 			= 691,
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
					@varISA05 = 'ZZ', 
					@varISA06 = '01-0278678', 
					@varISA07 = 'ZZ', 
					@varISA08 = '42-0127290', 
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
					@varGS02 = '010278678', 
					@varGS03 = '42-0127290', 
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

/*******************
	1000 A - Sponsor Name
*******************/
EXEC sp_834_InsertN1_1000A_SponsorName	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
					'P5', 			--@varN101, 
					'Ares Corporation', 		--@varN102, 
					'ZZ', 			--@varN103, 
					'943161428', 		--@varN104, 
					@numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID

										
/*******************
	1000 B - Payer Name
*******************/
EXEC sp_834_InsertN1_1000B_PayerName	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
					'IN', 			--@varN101, 
					'Principal Life Insurance Company',	--@varN102, 
					'FI',			--@varN103, 
					'420127290',		--@varN104, 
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


/***********************************************

	Richard W Collins		06/21/2005	
	
	Per TD #4238 Remove period (.) commas (,) and apostrophes (')
	from Name and Address fields.

	Jason V Carden			10/21/2005
	Per TD #324 Replaced BR(s) with UPDATE statements.  Added '-' and '`'.
	
***********************************************/
UPDATE DO 
SET NM103_Name_Last_Org_Name = REPLACE (REPLACE (REPLACE (REPLACE (REPLACE (NM103_Name_Last_Org_Name, '''', ''), '-', ''), ',', ''), '.', ''), '`', '')
FROM DATAOUT834NM1 DO
WHERE mapEmployersID = @intEmployersID
AND mapjobsid = @intJobsID
AND NM103_Name_Last_Org_Name LIKE '%[-,.`'']%'  
/*
exec sp_br_ReplaceField	@intEmployersID, @intJobsID, 'DataOut834NM1', 'NM103_Name_Last_Org_Name','.', ''
exec sp_br_ReplaceField	@intEmployersID, @intJobsID, 'DataOut834NM1', 'NM103_Name_Last_Org_Name',',', ''
exec sp_br_ReplaceField	@intEmployersID, @intJobsID, 'DataOut834NM1', 'NM103_Name_Last_Org_Name','''''', ''
*/
UPDATE DO 
SET NM104_Name_First = REPLACE (REPLACE (REPLACE (REPLACE (REPLACE (NM104_Name_First, '''', ''), '-', ''), ',', ''), '.', ''), '`', '')
FROM DATAOUT834NM1 DO
WHERE mapEmployersID = @intEmployersID
AND mapjobsid = @intJobsID
AND NM104_Name_First LIKE '%[-,.`'']%'
/*
exec sp_br_ReplaceField	@intEmployersID, @intJobsID, 'DataOut834NM1', 'NM104_Name_First','.', ''
exec sp_br_ReplaceField	@intEmployersID, @intJobsID, 'DataOut834NM1', 'NM104_Name_First',',', ''
exec sp_br_ReplaceField	@intEmployersID, @intJobsID, 'DataOut834NM1', 'NM104_Name_First','''''', ''
*/
UPDATE DO 
SET NM105_Name_Middle = REPLACE (REPLACE (REPLACE (REPLACE (REPLACE (NM105_Name_Middle, '''', ''), '-', ''), ',', ''), '.', ''), '`', '')
FROM DATAOUT834NM1 DO
WHERE mapEmployersID = @intEmployersID
AND mapjobsid = @intJobsID
AND NM105_Name_Middle LIKE '%[-,.`'']%'
/*
exec sp_br_ReplaceField	@intEmployersID, @intJobsID, 'DataOut834NM1', 'NM105_Name_Middle','.', ''
exec sp_br_ReplaceField	@intEmployersID, @intJobsID, 'DataOut834NM1', 'NM105_Name_Middle',',', ''
exec sp_br_ReplaceField	@intEmployersID, @intJobsID, 'DataOut834NM1', 'NM105_Name_Middle','''''', ''
*/
UPDATE DO 
SET NM106_Name_Prefix = REPLACE (REPLACE (REPLACE (REPLACE (REPLACE (NM106_Name_Prefix, '''', ''), '-', ''), ',', ''), '.', ''), '`', '')
FROM DATAOUT834NM1 DO
WHERE mapEmployersID = @intEmployersID
AND mapjobsid = @intJobsID
AND NM106_Name_Prefix LIKE '%[-,.`'']%'
/*
exec sp_br_ReplaceField	@intEmployersID, @intJobsID, 'DataOut834NM1', 'NM106_Name_Prefix','.', ''
exec sp_br_ReplaceField	@intEmployersID, @intJobsID, 'DataOut834NM1', 'NM106_Name_Prefix',',', ''
exec sp_br_ReplaceField	@intEmployersID, @intJobsID, 'DataOut834NM1', 'NM106_Name_Prefix','''''', ''
*/
UPDATE DO 
SET NM107_Name_Suffix = REPLACE (REPLACE (REPLACE (REPLACE (REPLACE (NM107_Name_Suffix, '''', ''), '-', ''), ',', ''), '.', ''), '`', '')
FROM DATAOUT834NM1 DO
WHERE mapEmployersID = @intEmployersID
AND mapjobsid = @intJobsID
AND NM107_Name_Suffix LIKE '%[-,.`'']%'
/*
exec sp_br_ReplaceField	@intEmployersID, @intJobsID, 'DataOut834NM1', 'NM107_Name_Suffix','.', ''
exec sp_br_ReplaceField	@intEmployersID, @intJobsID, 'DataOut834NM1', 'NM107_Name_Suffix',',', ''
exec sp_br_ReplaceField	@intEmployersID, @intJobsID, 'DataOut834NM1', 'NM107_Name_Suffix','''''', ''
*/
UPDATE DO 
SET N301_Address_Information = REPLACE (REPLACE (REPLACE (REPLACE (REPLACE (N301_Address_Information, '''', ''), '-', ''), ',', ''), '.', ''), '`', '')
FROM DataOut834N3 DO
WHERE mapEmployersID = @intEmployersID
AND mapjobsid = @intJobsID
AND N301_Address_Information LIKE '%[-,.`'']%'
/*
exec sp_br_ReplaceField	@intEmployersID, @intJobsID, 'DataOut834N3', 'N301_Address_Information','.', ''
exec sp_br_ReplaceField	@intEmployersID, @intJobsID, 'DataOut834N3', 'N301_Address_Information',',', ''
exec sp_br_ReplaceField	@intEmployersID, @intJobsID, 'DataOut834N3', 'N301_Address_Information','''''', ''
*/
UPDATE DO 
SET N302_Address_Information = REPLACE (REPLACE (REPLACE (REPLACE (REPLACE (N302_Address_Information, '''', ''), '-', ''), ',', ''), '.', ''), '`', '')
FROM DataOut834N3 DO
WHERE mapEmployersID = @intEmployersID
AND mapjobsid = @intJobsID
AND N302_Address_Information LIKE '%[-,.`'']%'
/*
exec sp_br_ReplaceField	@intEmployersID, @intJobsID, 'DataOut834N3', 'N302_Address_Information','.', ''
exec sp_br_ReplaceField	@intEmployersID, @intJobsID, 'DataOut834N3', 'N302_Address_Information',',', ''
exec sp_br_ReplaceField	@intEmployersID, @intJobsID, 'DataOut834N3', 'N302_Address_Information','''''', ''
*/
UPDATE DO 
SET N401_City_Name = REPLACE (REPLACE (REPLACE (REPLACE (REPLACE (N401_City_Name, '''', ''), '-', ''), ',', ''), '.', ''), '`', '')
FROM DataOut834N4 DO
WHERE mapEmployersID = @intEmployersID
AND mapjobsid = @intJobsID
AND N401_City_Name LIKE '%[-,.`'']%'
/*
exec sp_br_ReplaceField	@intEmployersID, @intJobsID, 'DataOut834N4', 'N401_City_Name','.', ''
exec sp_br_ReplaceField	@intEmployersID, @intJobsID, 'DataOut834N4', 'N401_City_Name',',', ''
exec sp_br_ReplaceField	@intEmployersID, @intJobsID, 'DataOut834N4', 'N401_City_Name','''''', ''
*/
UPDATE DO 
SET N402_State_Or_Prov_Code = REPLACE (REPLACE (REPLACE (REPLACE (REPLACE (N402_State_Or_Prov_Code, '''', ''), '-', ''), ',', ''), '.', ''), '`', '')
FROM DataOut834N4 DO
WHERE mapEmployersID = @intEmployersID
AND mapjobsid = @intJobsID
AND N402_State_Or_Prov_Code LIKE '%[-,.`'']%'
/*
exec sp_br_ReplaceField	@intEmployersID, @intJobsID, 'DataOut834N4', 'N402_State_Or_Prov_Code','.', ''
exec sp_br_ReplaceField	@intEmployersID, @intJobsID, 'DataOut834N4', 'N402_State_Or_Prov_Code',',', ''
exec sp_br_ReplaceField	@intEmployersID, @intJobsID, 'DataOut834N4', 'N402_State_Or_Prov_Code','''''', ''
*/
UPDATE DO 
SET N403_Postal_Code = REPLACE (REPLACE (REPLACE (REPLACE (REPLACE (N403_Postal_Code, '''', ''), '-', ''), ',', ''), '.', ''), '`', '')
FROM DataOut834N4 DO
WHERE mapEmployersID = @intEmployersID
AND mapjobsid = @intJobsID
AND N403_Postal_Code LIKE '%[-,.`'']%'
/*
exec sp_br_ReplaceField	@intEmployersID, @intJobsID, 'DataOut834N4', 'N403_Postal_Code','.', ''
exec sp_br_ReplaceField	@intEmployersID, @intJobsID, 'DataOut834N4', 'N403_Postal_Code',',', ''
exec sp_br_ReplaceField	@intEmployersID, @intJobsID, 'DataOut834N4', 'N403_Postal_Code','''''', ''
*/
UPDATE DO 
SET N404_Country_Code = REPLACE (REPLACE (REPLACE (REPLACE (REPLACE (N404_Country_Code, '''', ''), '-', ''), ',', ''), '.', ''), '`', '')
FROM DataOut834N4 DO
WHERE mapEmployersID = @intEmployersID
AND mapjobsid = @intJobsID
AND N404_Country_Code LIKE '%[-,.`'']%'
/*
exec sp_br_ReplaceField	@intEmployersID, @intJobsID, 'DataOut834N4', 'N404_Country_Code','.', ''
exec sp_br_ReplaceField	@intEmployersID, @intJobsID, 'DataOut834N4', 'N404_Country_Code',',', ''
exec sp_br_ReplaceField	@intEmployersID, @intJobsID, 'DataOut834N4', 'N404_Country_Code','''''', ''
*/



--Conversions
EXEC sp_834_Conversion		@intJobsID

EXEC sp_834_FieldConversion	@intEmployersID, 
				@intJobsID

/**********************************************

	Richard W Collins		06/14/2005
	
	Set HD04 to 005:48037 when no other mapping
	has been made and a state code is displayed.

***********************************************/

UPDATE		HD
SET			HD.[HD04_Plan_Cvrg_Description] = '005:48037'
FROM		DataOut834HD HD
WHERE		HD.[mapJobsID] = @intJobsID
AND			Len(HD.[HD04_Plan_Cvrg_Description]) <= 2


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
