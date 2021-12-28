CREATE PROCEDURE [STAGE].[sp_JobLogic_SDCC_C01_834_Aetna_Medical]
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
Purpose :	This Proc will run Job specific logic for the 834 data feed from **SDCC** to **Aetna Medical**

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Author	:	Gopala				07/24/2006									

History	:	Gopala				09/25/2006
									Modified custom logic for HD04 per TD #1666
			Gopala				10/17/2006		Modified
									Added logic 348 date logic per TD #1738 
								
			Richard W Collins	01/11/2007		Modified per TD #2062 and ITG #46912
									Bug fix on DTP 348 customized logic

			Bobby Viall			05/15/2007	TD #2318 / ITG #53925
									Added logic to filter 348 max date.

			Bobby Viall			08/08/2008	TD #3077
									Added products 47 & 48.
									
			Richard W Collins	09/15/2008	TD #3077
									Fixed issue with FAM in HD05

			Bobby Viall			08/24/2009	TD #3543
									Updated HD04 logic in loop 2300

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 92
SET		@intJobsID 			= 922
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_SDCC_C01_834_Aetna_Medical]	@intEmployersID, 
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

	SET 	@intEmployersID		= 92
	SET		@intJobsID 			= 922
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_SDCC_C01_Aetna_Medical'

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
					@varISA02 = '          ', 
					@varISA03 = '00', 
					@varISA04 = '          ', 
					@varISA05 = '30', 
					@varISA06 = '010278678', 
					@varISA07 = 'ZZ', 
					@varISA08 = '042064683T', 
					@varISA11 = 'U', 
					@varISA12 = '00401', 
					@varISA13 = @varIsaID, 
					@varISA14 = '0', 
					@varISA16 = '>'



/************************
	GS
************************/
EXEC @numGsRecordID = sp_834_InsertGS	@intEmployersID, @intJobsID, @intLogLoadID, @intTestMode, 
					@varGS01 = 'BE', 
					@varGS02 = '010278678', 
					@varGS03 = 'CLAYCOUNTY', 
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
SET @varLogMsg = '834 Transaction Set Policy'	

EXEC sp_834_InsertREF_TransactionSetPolicyNumber	@intEmployersID, @intJobsID, 
							@intLogLoadID, @intTestMode, 
							@varREF02 = '0883373+US+0295336', 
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


													
/******************
	DTP - File Effective Date
******************/
SET @varLogMsg = '834 File Effective Date'

DECLARE @varCurrentDate DateTime
SET @varCurrentDate = CONVERT(varchar, GETDATE(), 112)

EXEC sp_834_InsertDTP_FileEffectiveDate		@intEmployersID, @intJobsID, @intLogLoadID, @intTestMode,
						@varDTP01		= '007',
						-- @varDTP03		= '20000101',
						@varDTP03		= @varCurrentDate,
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
					'Clay County District Schools', 		--@varN102, 
					'ZZ', 			--@varN103, 
					'596000552', 		--@varN104, 
					@numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID
					
	
									
/*******************
	1000 B - Payer Name
*******************/
EXEC sp_834_InsertN1_1000B_PayerName	@intEmployersID, @intJobsID, @intLogLoadID, @intTestMode, 
					'IN', 			--@varN101, 
					'AETNA',	--@varN102, 
					'FI',			--@varN103, 
					'953402799',		--@varN104, 
					@numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID
					

/*******************
	1000 C - TPA / Broker Name
*******************/
EXEC @num1000C = sp_834_InsertN1_1000C_TPABrokerName	@intEmployersID, @intJobsID, @intLogLoadID, @intTestMode, 
					'TV',			--@varN101, 
					'UNUMPROVIDENT CAMPUS',	--@varN102, 
					'FI',			--@varN103, 
					'010278678',		--@varN104, 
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


/************************************
	Set IncludeInFile Flag for 2320 Loops to 5 when COB03 = '6'
************************************/

UPDATE	REF
SET		IncludeInFile = 5
FROM	DataOut834COB COB
		INNER JOIN DataOut834REF REF
			ON	REF.[mapJobsID] 		= 	COB.[mapJobsID]
			AND	REF.[PersonsMapperID] 	= 	COB.[PersonsMapperID]
			AND REF.[mapSegmentID]  	= 	58
WHERE	COB.[mapJobsID] = @intJobsID
AND	COB.[COB03_Benefits_Coord_Code] = '6'


UPDATE	N1
SET		IncludeInFile = 5
FROM	DataOut834COB COB
		INNER JOIN DataOut834N1 N1
			ON	N1.[mapJobsID] 		= 	COB.[mapJobsID]
			AND	N1.[PersonsMapperID] 	= 	COB.[PersonsMapperID]
			AND N1.[mapSegmentID]  	= 	59
WHERE	COB.[mapJobsID] = @intJobsID
AND		COB.[COB03_Benefits_Coord_Code] = '6'
		
		
UPDATE	DTP
SET		IncludeInFile = 5
FROM	DataOut834COB COB
		INNER JOIN DataOut834DTP DTP
			ON	DTP.[mapJobsID] 		= 	COB.[mapJobsID]
			AND	DTP.[PersonsMapperID] 	= 	COB.[PersonsMapperID]
			AND DTP.[mapSegmentID]  	= 	60
WHERE	COB.[mapJobsID] = @intJobsID
AND		COB.[COB03_Benefits_Coord_Code] = '6'



SET @varLogMsg = '834 Pre Track Changes Job Logic'

UPDATE DataOut834HD
SET [HD04_Plan_Cvrg_Description] = 
			'US+'+ '0295336+'+ 
	 (			CASE
				WHEN EC.[OptionsID] IN ('2', '7') AND E.[PersonStatusID] in ('4', '14')THEN '00002+' + 'OXVC '
				WHEN EC.[OptionsID] IN ('1', '5') AND E.[PersonStatusID] in ('4', '14')THEN '00001+' + 'PTXXC'
				ELSE NULL
			END
	 ) + '+001'
		FROM	DataOutSingleBAFFEmployees AS E
			INNER JOIN DataOutSingleBAFFEmployeeCoverage AS EC
				ON 	EC.[PersonsID] 		= 	E.[PersonsID]
				AND	EC.[ProductsID]		= 	'1'
				AND	EC.[OptionsID]		IN	('1','2','5','7')
			INNER JOIN	DataOut834HD AS DO
				ON 	EC.[PersonsID] 		= 	DO.[PersonsID]
		WHERE	E.[mapJobsID]	=	@intJobsID
		AND	E.[MapperID] 	= 	DO.[PersonsMapperID]
--		AND	DO.[IsSubscriber] =1
		
/*	-- removed per TD#3543
UPDATE DataOut834HD
SET [HD04_Plan_Cvrg_Description] = 
			'001+'+ '0883373+'+ '011+' + '00001+' + 
	 (			CASE
				WHEN EC.[OptionsID] = '3' AND E.[State] = 'FL' AND EC.[CoverageLevelsID] = 1 THEN '40100+' 
				WHEN EC.[OptionsID] IN ('3','4') AND E.[State] = 'FL' AND EC.[CoverageLevelsID] <> 1 THEN '45100+'
					ELSE NULL
			END
	 ) + '513+'
		FROM	DataOutSingleBAFFEmployees AS E
			INNER JOIN DataOutSingleBAFFEmployeeCoverage AS EC
				ON 	EC.[PersonsID] 		= 	E.[PersonsID]
				AND	EC.[ProductsID]		= 	'1'
				AND	EC.[OptionsID]		IN	('3','4')
			INNER JOIN	DataOut834HD AS DO
				ON 	EC.[PersonsID] 		= 	DO.[PersonsID]
		WHERE	E.[mapJobsID]	=	@intJobsID
		AND	E.[MapperID] 	= 	DO.[PersonsMapperID]
--		AND	DO.[IsSubscriber] =1
*/
	
		
-- updated per TD#3543
UPDATE DataOut834HD
SET [HD04_Plan_Cvrg_Description] = '001+'+ '0883373+'+ '013+' + '00001+' + 
	(			CASE
					WHEN EC.[CoverageLevelsID]	= '1'				THEN '60100+' + '513'
					WHEN EC.[CoverageLevelsID]	IN ('3','42','46')	THEN '70100+' + '513'
				END
	)
		FROM	DataOutSingleBAFFEmployees AS E
			INNER JOIN DataOutSingleBAFFEmployeeCoverage AS EC
				ON 	EC.[PersonsID] 	= 	E.[PersonsID]
				AND	EC.[ProductsID]	= 	'1'
				AND	EC.[OptionsID]	=	'8'
			INNER JOIN	DataOut834HD AS DO
				ON 	EC.[PersonsID] 	= 	DO.[PersonsID]
		WHERE	E.[mapJobsID]		=	@intJobsID
			AND	E.[MapperID] 		= 	DO.[PersonsMapperID]
		
		
-- updated per TD#3543
UPDATE DataOut834HD
SET [HD04_Plan_Cvrg_Description] = '001+'+ '0883373+'+ '013+' + '00001+' +'70100+' + '513'
		FROM	DataOutSingleBAFFEmployees AS E
			INNER JOIN DataOutSingleBAFFEmployeeCoverage AS EC
				ON 	EC.[PersonsID] 			= 	E.[PersonsID]
				AND	EC.[ProductsID]			= 	'1'
				AND	EC.[OptionsID]			=	'9'
				AND	EC.[CoverageLevelsID]	IN	('14','35')
			INNER JOIN	DataOut834HD AS DO
				ON 	EC.[PersonsID] 			= 	DO.[PersonsID]
		WHERE	E.[mapJobsID]				=	@intJobsID
			AND	E.[MapperID] 				= 	DO.[PersonsMapperID]
		
		
/*	-- removed per TD#3543
UPDATE DataOut834HD
SET [HD04_Plan_Cvrg_Description] = 
			'001+'+ 
	 (			CASE
				WHEN EC.[OptionsID] = '2' THEN '0883373+'+ '013+' + '00001+70100+513'
				WHEN EC.[OptionsID] = '3' THEN '0883373+'+ '013+' + '00001+70100+513'
					ELSE NULL
			END
	 ),
	 [HD05_Coverage_Level_Code] = NULL
		FROM	DataOutSingleBAFFEmployees AS E
			INNER JOIN DataOutSingleBAFFEmployeeCoverage AS EC
				ON 	EC.[PersonsID] 		= 	E.[PersonsID]
				AND	EC.[ProductsID]		= 	'48'
				AND	EC.[OptionsID]		IN	('2','3')
			INNER JOIN	DataOut834HD AS DO
				ON 	EC.[PersonsID] 		= 	DO.[PersonsID]
		WHERE	E.[mapJobsID]	=	@intJobsID
		AND	E.[MapperID] 	= 	DO.[PersonsMapperID]
		AND	DO.[IsSubscriber] =0		
*/

IF @@ERROR != 0 
	BEGIN

		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg



/*
TD #1738
348	Benefit Begin (The greatest date of 10/01/2006, CoverageBeginDate, CoverageChangeDate, 
CoverageEndDate for Subscriber and all dependents.  E.g. if dependent A's CoverageBeginDate 
is greatest date of all the dates for Subscriber and other dependents, then populate dependent 
A's CoverageBeginDate for all members for this element.)) 
*/

--DECLARE @PlanYearBegin VARCHAR(20)
DECLARE @PlanYearBegin as datetime
-- TD #2062
-- Used 10/1/yyyy instead of 01/01/yyyy
--SET @PlanYearBegin = CAST(DATEPART(yyyy, GETDATE()) AS VARCHAR) + '1001'
--SET @PlanYearBegin = CAST(DATEPART(yyyy, GETDATE()) AS VARCHAR) + '0101'

SELECT @PlanYearBegin = ProductPlanStartDate
FROM camProducts
WHERE employerkey = '1'

UPDATE DO
SET DTP03_Date_Time_Period = CONVERT(VARCHAR, dbo.mapMaxDate(a.NewValue, @PlanYearBegin), 112)
FROM DataOut834DTP DO
JOIN 	(
	SELECT SubscriberMapperID, 'NewValue' = MAX(ISNULL(DTP03_Date_Time_Period, ''))
	FROM DataOut834DTP
	WHERE mapJobsID = @intJobsID
		-- TD #2318 begin
		AND mapSegmentID = 48
		AND DTP01_Date_Time_Qualifier = '348'
		-- TD #2318 end
	GROUP BY SubscriberMapperID
	)a 
ON a.SubscriberMapperID = DO.SubscriberMapperID
WHERE DO.mapJobsID = @intJobsID
AND DTP01_Date_Time_Qualifier IN ('348')

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 12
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
	Select @varSPName = OBJECT_NAME(@@PROCID)
	
	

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