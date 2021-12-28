CREATE PROCEDURE stage.sp_JobLogic_FBO_Holman_C05_ANSI_834_Metlife
        (  
        @intEmployersID  as int,   
        @intJobsID    as int,  
        @intLogLoadID  as int,  
        @intTestMode  as int,  
        @intAuditMode  as int,  
        @intTrackChanges  as int  
        )  


AS


/******************************************************************
Purpose :	This Proc will run Job specific logic for the 834 data feed from **FBO Holman-Campus** to **Metlife**

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Gopala		08/20/2006

History:	

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= xx
SET		@intJobsID 			= xxx
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_FBO_Holman_C05_ANSI_834_Metlife]	@intEmployersID, 
													@intJobsID,
													@intLogLoadID,
													@intTestMode,
													@intAuditMode,
													@intTrackChanges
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
	DECLARE	@intEmployersID		int
	DECLARE	@intJobsID			int
	DECLARE	@intLogLoadID		int
	DECLARE	@intTestMode		int
	DECLARE	@intAuditMode		int
	DECLARE	@intTrackChanges	int

	SET 	@intEmployersID		= xx
	SET		@intJobsID 			= xxx
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_FBO_Holman_C05_ANSI_834_Metlife'

SET @varLogMsg = 'sp_834_GetInterchangeCtrlNumber'	

EXEC sp_834_GetInterchangeCtrlNumber 	@intEmployersID, 
					@intJobsID, 
					@varIsaID OUTPUT       
					
					
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END
	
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
		

/*******************************
		ISA
*******************************/
SET @varLogMsg = '834 Header Mapping'		

EXEC @numIsaRecordID = sp_834_InsertISA	@intEmployersID, @intJobsID, @intLogLoadID, @intTestMode, 
										@varISA01 = '00', 
										@varISA02 = '', 
										@varISA03 = '00', 
										@varISA04 = '', 
										@varISA05 = 'ZZ', 
										@varISA06 = 'HOLMAN', 
										@varISA07 = 'ZZ', 
										@varISA08 = 'METLIFE00093788', 
										@varISA11 = 'U', 
										@varISA12 = '00401', 
										@varISA13 = @varIsaID, 
										@varISA14 = '1', 
										@varISA16 = ':'



/************************
	GS
************************/
EXEC @numGsRecordID = sp_834_InsertGS	@intEmployersID, @intJobsID, @intLogLoadID, @intTestMode, 
										@varGS01 = 'BE', 
										@varGS02 = 'HOLMAN', 
										@varGS03 = 'METLIFEUIS', 
										@varGS06 = @varGsID, 
										@varGS07 = 'X', 
										@varGS08 = '004010X095A1', 
										@numIsaRecordID = @numIsaRecordID, 
										@numParentRecordID = @numIsaRecordID
					
	

/***********************
	ST
***********************/
EXEC @numStRecordID = sp_834_InsertST	@intEmployersID, @intJobsID, @intLogLoadID, @intTestMode, 
					@varST02 = @varStID, 
					@numIsaRecordID = @numIsaRecordID, 
					@numGsRecordID = @numGsRecordID, 
					@numParentRecordID = @numGsRecordID



/*********************
	BGN
*********************/
EXEC sp_834_InsertBGN	@intEmployersID, @intJobsID, @intLogLoadID, @intTestMode, 
			@varBGN01 = '00', 
			@varBGN08 = @varBGN08, 
			@intSendTimeCode = 1, 
			@numIsaRecordID = @numIsaRecordID, 
			@numGsRecordID = @numGsRecordID, 
			@numStRecordID = @numStRecordID, 
			@numParentRecordID = @numStRecordID

	

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END


EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg		




/*********************
	BGN
*********************/
/*
SET @varLogMsg = '834 Transaction Set Policy'	

EXEC sp_834_InsertREF_TransactionSetPolicyNumber	@intEmployersID, @intJobsID, 
							@intLogLoadID, @intTestMode, 
							@varREF02 = '000000000000PM056110001', 
							@numIsaRecordID = @numIsaRecordID, 
							@numGsRecordID = @numGsRecordID, 
							@numStRecordID = @numStRecordID, 
							@numParentRecordID = @numStRecordID						



							
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END
	
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg								
*/

													
/******************
	DTP - File Effective Date
******************/
SET @varLogMsg = '834 File Effective Date'

DECLARE @varCurrentDate DateTime
SET @varCurrentDate = CONVERT(varchar, GETDATE(), 112)

EXEC sp_834_InsertDTP_FileEffectiveDate		@intEmployersID, @intJobsID, @intLogLoadID, @intTestMode,
											@varDTP01			= '382',
											-- @varDTP03			= '20000101',
											@varDTP03			= @varCurrentDate,
											@numIsaRecordID 	= @numIsaRecordID, 
											@numGsRecordID 		= @numGsRecordID, 
											@numStRecordID 		= @numStRecordID, 
											@numParentRecordID 	= @numStRecordID
						


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 	@varLogMsg							

	

/*******************
	1000 A - Sponsor Name
*******************/
SET @varLogMsg = '834 Loop 1000 Mapping'

EXEC sp_834_InsertN1_1000A_SponsorName	@intEmployersID, @intJobsID, @intLogLoadID, @intTestMode, 
										'P5', 			--@varN101, 
										'HOLMAN', 		--@varN102, 
										'ZZ', 			--@varN103, 
										'210610247', 	--@varN104, 
										@numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID
					
	
									
/*******************
	1000 B - Payer Name
*******************/
EXEC sp_834_InsertN1_1000B_PayerName	@intEmployersID, @intJobsID, @intLogLoadID, @intTestMode, 
										'IN', 			--@varN101, 
										'METLIFE',		--@varN102, 
										'FI',			--@varN103, 
										'135581829',	--@varN104, 
										@numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID

					

/*******************
	1000 C - TPA / Broker Name
*******************/
EXEC @num1000C = sp_834_InsertN1_1000C_TPABrokerName	@intEmployersID, @intJobsID, @intLogLoadID, @intTestMode, 
														'TV',					--@varN101, 
														'UNUMPROVIDENT CAMPUS',	--@varN102, 
														'FI',					--@varN103, 
														'010278678',			--@varN104, 
														@numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID

										


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg 						



							
/************************************************
	***************************************
		Insert the Dynamic Mapping Group 1
	***************************************
************************************************/
SET @varLogMsg = 'Dynamic Mapping'

EXEC sp_br_DynamicMapping	@intEmployersID, 
							@intJobsID, 
							@intLogLoadID, 
							1


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg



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

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg



/*************************************************************************
	834 Field Conversions
*************************************************************************/

SET @varLogMsg = '834 Field Conversions'

EXEC sp_834_FieldConversion	@intEmployersID, @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/*************************************************************************
	Pre track changes Job Logic  (normally all custom logic done HERE)
*************************************************************************/

SET @varLogMsg = '834 Pre Track Changes Job Logic'


/************************************************
		Convert the Coverage Levels based on the the Relation Type
************************************************/
UPDATE	DO
SET		[HD06_Count] = 
			(
				SELECT 	MAX([DependentRelationID])
				FROM	DataOutSingleBAFFEmployees AS E
						INNER JOIN DataOutSingleBAFFEmployeeCoverage AS EC
							ON 	EC.[PersonsID] 		= 	E.[PersonsID]
							AND	EC.[ProductsID]		= 	'2'
							AND	EC.[OptionsID]		= 	'13'
						INNER JOIN DataOutSingleBAFFDependents AS D
							ON	D.[PersonsID] 		=	E.[PersonsID]
						INNER JOIN DataOutSingleBAFFDependentCoverage AS DC
							ON	DC.[DependentsID] 	=	D.[DependentsID]
							AND	DC.[ProductsID]		= 	EC.[ProductsID]
							AND	DC.[OptionsID]		= 	EC.[OptionsID]
				WHERE	E.[mapJobsID]	=	@intJobsID
				AND		E.[MapperID] 	= 	DO.[MapperID]
			)
FROM	DataOut834HD AS DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[IsSubscriber] = 1


UPDATE	DO
SET		[HD05_Coverage_Level_Code] = 
			CASE [CoverageLevelBAFFCode]
				WHEN 5 THEN 									-- Family
					CASE DR.[eeDependentRelationID]
						WHEN 1 THEN 'ECH'
						WHEN 2 THEN 'FAM'
						ELSE [HD05_Coverage_Level_Code]
					END
				WHEN 15 THEN 									-- Employee + 1
					CASE DR.[eeDependentRelationID]
						WHEN 1 THEN 'E1D'						-- Dependent is child
						WHEN 2 THEN 'ESP'						-- Dependent is spouse
						ELSE [HD05_Coverage_Level_Code]
					END
			END
FROM	DataOut834HD DO
		INNER JOIN cameeDependentRelation DR
			ON DO.[HD06_Count] = DR.[eeDependentRelationID]
WHERE	DO.[mapJobsID] = @intJobsID

-- Moved by RWC on 12/22/04 to prevent erasing IND coverage from update statement for ECH, FAM, E1D, ESP above.
-- 4/15/2005 (Jason) Added line at end of block to check for Subscribers ONLY.
UPDATE	DO
SET	[HD05_Coverage_Level_Code] = 'IND'						-- Employee Only
FROM	DataOut834HD DO
WHERE	DO.[mapJobsID] = @intJobsID
AND	DO.[IsSubscriber] = 1
AND	[CoverageLevelBAFFCode] = '1'

-- RWC mods 12/22/2004 end


--Clear the HD06 Field
UPDATE	DO
SET		[HD06_Count] = NULL
FROM	DataOut834HD DO
WHERE	[mapJobsID] = @intJobsID
AND		[HD06_Count] IS NOT NULL


/************************************************
		Populate INS17 if family members have the same birthdate
************************************************/
create table #tmpDependents(DependentsMapperID	uniqueidentifier)
      
INSERT	INTO #tmpDependents
SELECT	DISTINCT DependentsMapperID
FROM	DataOutSingleBAFFDependents
WHERE	[mapJobsID] = @intJobsID
GROUP BY
		DependentsMapperID
HAVING COUNT(DateOfBirth) > 1

UPDATE	DO
SET		[INS17_Number] = DE.[DependentOrder]
FROM	DataOut834INS AS DO
		INNER JOIN #tmpDependents AS tDE
			ON	tDE.[DependentsMapperID] = DO.[DependentsMapperID]
		INNER JOIN DataOutSingleBAFFDependents AS DE
			ON 	DE.[mapJobsID] 			= DO.[mapJobsID]
			AND	DE.[DependentsMapperID] = tDE.[DependentsMapperID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[IsSubscriber] = 0


DROP TABLE #tmpDependents

--Track Changes
EXEC sp_TrackChanges_834_Standard	@intEmployersID, 
									@intJobsID,
									@intTestMode,
									@intLogLoadID,
									@intAuditMode
							

									
/*
	Richard W Collins
	
	TD #3465
	
	Remove Extra HD loops and associated DTP 348/349 & REF 1L Segments from file\
	by setting the include in file flag =57	for those Products showing as duplicates
	
	Since this interface pulls 2 sets of product / option combinations it is possible to
	switch between the two from one product to another.  The carrier does not want to see
	extra HD loops for those termination and new coverages.  This is to be transparent from 
	their end that any change between these products has occured.
	
*/

-- Temp table to hold those Subscribers info for products no longer enrolled
Create table #HDFix
(
	SubscriberMapperID uniqueidentifier,
	PersonsID	int,
	InvalidProduct  varchar(10)
)

-- Populate this table with any SubscriberMapperID / PersonsID from those HD records with a value from both 
-- products.  (i.e. 2 or more HD records)
Insert Into #HDFix (SubscriberMapperID,PersonsID)
-- Subscriber Mapper ID of the HD loops with incorrect # of records
	SELECT 		SubscriberMapperID, PersonsID from dataout834HD
	WHERE 		mapJobsID = @intJobsID
	AND			IsSubscriber = 1
	Group by 	SubscriberMapperID, PersonsID
	Having		Count(PersonsID) > 1

-- Save the product which is no longer enrolled.
UPDATE 	#HDFix
SET 	InvalidProduct = ProductsID
FROM	DataOutBAFFEmployeeCoverage DE
JOIN	#HDFix HD on DE.PersonsID = HD.PersonsID
where	DE.ProductsID in (2,73)
and	
	(DE.CoverageEndDate Is Not NULL
		OR
	 DE.OptionsID = 99)

-- In those cases where AppPersonCoverage has both records and consolidation 
-- causes the DataOutBAFFEmployeeCoverage to show both as active, eliminate product #2
UPDATE 	#HDFix
SET 	InvalidProduct = '2'
WHERE	IsNull(InvalidProduct,'') = ''

-- 
-- Flag the HD loops as do not include in file
-- for any records found in the temp table
--
UPDATE	DataOut834HD
SET		IncludeInFile = 57
FROM	DataOut834HD HD
JOIN 	#HDFix FX on HD.SubscriberMapperID = FX.SubscriberMapperID
where 	mapJobsID = @intJobsID
and		HD.ProductBaffCode = FX.InvalidProduct


-- Propagate changes to DTP 348/349 and REF 1L
UPDATE 	DTP
SET		IncludeInFile = 57
FROM 	DataOut834HD HD
JOIN 	DataOut834DTP DTP 	ON  HD.mapJobsID = DTP.mapJobsID
		AND HD.MapperID = DTP.MapperID
		AND HD.mapDMTableID = dbo.ParentDMTableID(DTP.mapDMTableID, default)
		AND	HD.ProductBAFFCode = DTP.ProductBAFFCode
WHERE 	HD.mapJobsID = @intJobsID
AND 	HD.IncludeInFile = 57
AND		DTP.IncludeInFile = 1

UPDATE 	REF
SET		IncludeInFile = 57
FROM 	DataOut834HD HD
JOIN 	DataOut834REF REF 	ON  HD.mapJobsID = REF.mapJobsID
		AND HD.MapperID = REF.MapperID
		AND HD.mapDMTableID = dbo.ParentDMTableID(REF.mapDMTableID, default)
		AND	HD.ProductBAFFCode = REF.ProductBAFFCode
WHERE 	HD.mapJobsID = @intJobsID
AND 	HD.IncludeInFile = 57
AND		REF.IncludeInFile = 1

-- Drop Temp table
Drop Table #HDFix

									
/*
	Richard W Collins
	
	END	TD #3465 Modifications

*/



IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg




/*************************************************************************
	834 Track Changes
*************************************************************************/
SET @varLogMsg = '834 Track Changes'	

EXEC sp_TrackChanges_834_Standard	@intEmployersID, @intJobsID, @intTestMode, @intLogLoadID, @intAuditMode
					


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg					



/*************************************************************************
	Post track changes Job Logic 
	(NOT STANDARD 834 Protocol!!!  DO NOT ADD CODE HERE UNLESS WE ARE DOING SPECIAL TC WORK)
*************************************************************************/

/*
SET @varLogMsg = '834 Pre Track Changes Job Logic'




IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg
*/


/************************
	SE
************************/
SET @varLogMsg = '834 Trailer Records'

EXEC sp_834_InsertSE	@intEmployersID, @intJobsID, @intLogLoadID, @intTestMode, 
			@varSE02 	= @varStID, 
			@numIsaRecordID = @numIsaRecordID, 
			@numGsRecordID 	= @numGsRecordID, 
			@numStRecordID 	= @numStRecordID, 
			@numParentRecordID = @numStRecordID--@numGsRecordID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END
	
/************************
	GE
************************/
EXEC sp_834_InsertGE	@intEmployersID, @intJobsID, @intLogLoadID, @intTestMode, 
			@varGE02 	= @varGsID, 
			@numIsaRecordID = @numIsaRecordID, 
			@numGsRecordID 	= @numGsRecordID, 
			@numParentRecordID = @numGsRecordID--@numIsaRecordID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END
	
/************************
	IEA
************************/
EXEC sp_834_InsertIEA	@intEmployersID, @intJobsID, @intLogLoadID, @intTestMode,
			@varIEA02 = @varIsaID,
			@numIsaRecordID = @numIsaRecordID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END
	


EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg	


/************************
Update the RecordID's (ParentRecordID)
************************/
SET @varLogMsg = '834 Update Linked RecordIDs'

EXEC sp_834_Update_Linked_RecordID	@intEmployersID, 
					@intJobsID, 
					8 --8 is the INS Loop



					
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg		

/************************
Update the Count for SE
************************/
SET @varLogMsg = '834 Update Count for SE'
					
EXEC sp_834_UpdateCountForSE		@intEmployersID, 
									@intJobsID
				
									


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg	



RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 10 THEN 'Error There was a Problem with ' + @varLogMsg
			ELSE 'General Error at ' + Cast(@intError as varchar)
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	
	/*************************************************************************
		Log Error and Conclude Job Logging to mapDataProcessorMonitor
	*************************************************************************/
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, 'Error', @varMessage, 0, 0
	
	
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
