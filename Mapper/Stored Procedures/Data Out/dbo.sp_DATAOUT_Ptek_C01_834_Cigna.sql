create procedure stage.sp_DATAOUT_Ptek_C01_834_Cigna
				(
				@intEmployersID 	as int, 
				@intJobsID 		as int,
				@intFileLoadLogID	as int,
				@intTestMode		as int,
				@intAuditMode		as int
				)


AS


/******************************************************************
Purpose :   	This Proc will perform a Cigna 834 feed for Ptek

Inputs  :   	EmployersID,
		JobID,
		LoadLogID	
		TestModeFlag,
		AuditModeFlag
		
Returns :   	None


History	:   	Richard W Collins		10/21/2004	Created

Notes:		Richard W Collins		11/17/2004	Modified
		Updated N104 to remove hyphen per QB item #120

		Richard W Collins		11/22/2004	Modified
		Removed NetworkID from Loop 2300, REF02 Policy # per QB record 120

		Richard W Collins		12/07/2004	Modified
		Replaced HMO with NET code in Loop 2300, REF02 Policy #
		Added code to Map ECH to ESP for HD03 with relation code = 2 or 8		

		Nathan Johnson			01/25/2004	Modified
		Fixed bug in HD05 logic.
		
		Richard W Collins		02/16/2005	Modified
		Fixed another bug in HD05 Logic
		
		Jason V Carden			11/7/2005
		MODIFIED:
			 - Loop 1000A N103 - changed from 'FI' to 'ZZ'
			 - Removed trailing spaces from DO.OptionBAFFCode.

Sample:

DECLARE		@intEmployersID		int
DECLARE		@intJobsID		int

SET 		@intEmployersID		= 1
SET		@intJobsID 		= 558

exec 	sp_DATAOUT_Ptek_C01_834_Cigna @intEmployersID, @intJobsID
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
DECLARE		@intEmployersID 	as int, 
		@intJobsID 		as int,
		@intFileLoadLogID	as int,
		@intTestMode		as int
SELECT		@intEmployersID 	= 1, 
		@intJobsID 		= 558,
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
					@varISA06 = '01-0278678', 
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
					@varGS02 = '593090113', 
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
					'PTEK', 		--@varN102, 
					'ZZ', 			--@varN103, 
					'593090113', 		--@varN104, 
					@numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID

										
/*******************
	1000 B - Payer Name
*******************/
EXEC sp_834_InsertN1_1000B_PayerName	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
					'IN', 			--@varN101, 
					'CIGNA',		--@varN102, 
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


--Conversions
EXEC sp_834_Conversion		@intJobsID

EXEC sp_834_FieldConversion	@intEmployersID, 
				@intJobsID


/*
	Richard W Collins	11/22/04
	Removed NetworkID from Loop 2300, REF02 Policy # per QB record 120

*/

/*
UPDATE	DataOut834REF
SET	REF02_Reference_Ident=	'3209648'  +		 -- Account Number

		CASE DO.REF02_Reference_Ident 
			WHEN '5' 	THEN 'A002 ' 
		     	WHEN '2' 	THEN 'A003 ' 
			WHEN '1' 	THEN 'A004 ' 
			WHEN '3' 	THEN 'A006 ' 
			WHEN '6' 	THEN 'A006 ' END +
			'HMO  ' +
			ISNULL(ZIP.NetworkID,'     ')
FROM	DataOut834REF DO

	INNER JOIN DataOut834N4 N4
	On 	DO.MapperID = N4.MapperID
	AND	DO.mapJobsID = N4.mapJobsID	

	INNER JOIN carPtekCigna834ZipHMO ZIP 
	ON 	ZIP.Zip = N4.N403_Postal_Code

WHERE	DO.mapJobsID = @intJobsID
AND	DO.mapSegmentID = 50
AND	DO.OptionBAFFCode = '17'
*/

UPDATE	DataOut834REF
SET	REF02_Reference_Ident=	'3209648'  +		 -- Account Number
		CASE DO.REF02_Reference_Ident 
			WHEN '5' 	THEN 'A002 ' 
		     	WHEN '2' 	THEN 'A003 ' 
			WHEN '1' 	THEN 'A004 ' 
			WHEN '3' 	THEN 'A006 ' 
			WHEN '6' 	THEN 'A006 ' END +
		CASE DO.OptionBAFFCode
			WHEN '17' 	THEN 'NET'
			WHEN '18' 	THEN 'PPO'
			WHEN '19' 	THEN 'COMP' END 
FROM	DataOut834REF DO
WHERE	DO.mapJobsID = @intJobsID
AND	DO.mapSegmentID = 50
AND	DO.OptionBAFFCode IN ('17','18','19')


/* Richard W Collins - 2/15/05  Fixed another bug in HD05 Logic*/

UPDATE 		Sub_HD
SET 		HD05_Coverage_Level_Code = 'ESP'
FROM   		DataOut834HD 	Sub_HD  
INNER JOIN  DataOut834HD 	Dep_HD   
 			ON  	Sub_HD.mapJobsID 			= Dep_HD.mapJobsID   
 			AND  	Sub_HD.SubscriberMapperID 	= Dep_HD.SubscriberMapperID  
INNER JOIN 	DataOut834DTP 	Dep_DTP
 			ON  	Dep_HD.MapperID				= Dep_DTP.MapperID
 			AND 	Dep_HD.mapJobsID 			= Dep_DTP.mapJobsID
 			AND	 	dbo.ParentDMTableID(Dep_DTP.mapDMTableID, default) = Dep_HD.mapDMTableID
 			AND  	Sub_HD.IsSubscriber 		= 1  
 			AND  	Dep_HD.IsSubscriber 		= 0  
 			AND  	Sub_HD.IncludeInFile 		= 1  
WHERE  		Sub_HD.mapJobsID 					= @intJobsID  
AND  		Sub_HD.HD05_Coverage_Level_Code 	= 'ECH'  
AND  		Dep_HD.AdditionalInformation 		IN ('2','8')  
AND			Dep_DTP.DTP01_Date_Time_Qualifier 	= '349'
AND	
(
	Cast(Dep_DTP.DTP03_Date_Time_Period as datetime) > getdate()
	OR
	ISNULL(Dep_DTP.DTP03_Date_Time_Period,'') 	= ''
)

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
