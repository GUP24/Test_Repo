CREATE PROCEDURE [STAGE].[sp_JobLogic_Northside_C18_834_Humana_Medical]
	(  
		@intEmployersID  	as int,   
		@intJobsID    		as int,  
		@intLogLoadID  		as int,  
		@intTestMode  		as int,  
		@intAuditMode  		as int,  
		@intTrackChanges	as int  
	)  


AS

/******************************************************************
Purpose :	This Proc will run Job specific logic for the 834 data feed from **Northside** to **Humana**

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Gopala				10/11/2006

			Bobby Viall			03/16/2007	Modified	TD #2209
								Modified REF02 per TD.

			Bobby Viall			11/06/2007	Modified	TD #2636
								Modified 2300 REF02.
								
			Richard W Collins	07/17/2008	Modified	
								Fixed join issue for EmployersID (SQL 2005)
								Added DP Logging steps
								
			Richard W Collins	07/17/2008	Modified	
								Changed logic for REF02 Populate to use #tREF 

			Bobby Viall			11/18/2008	Modified	TD #3203
								Added mapping values for 2300 REF02 

			Bobby Viall			10/20/2009	Modified	TD #3631
								Changed some of the mapping values for 2300 REF02 Medical 

			Bobby Viall			12/07/2009	Modified	TD #3631
								Changed more of the mapping values for 2300 REF02 Medical
											
			Gopala				12/08/2009	Modified	TD #3631
								Corrected REF02 mapping from 60CR6VNS11 to 60CR6VNSI1.
								
			Anthony				03/16/2009	Modified	TD #3786
								Added partial UserName to Loop 2000
			
			Anthony Bowman		04/22/2010  Modified	TD #3821 
								Adding VLC product
								
			Anthony Bowman		06/14/2010	Modified	TD #92781 
								Don't add VLC/AG Loop if Campus UserName is Null

History:	

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 24
SET		@intJobsID 			= 936
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0

EXEC 	[dbo].[sp_JobLogic_Northside_C18_834_Humana_Medical]	@intEmployersID, 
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

DECLARE	@intFileLoadLogID		int

/*
	DECLARE	@intEmployersID		int
	DECLARE	@intJobsID			int
	DECLARE	@intLogLoadID		int
	DECLARE	@intTestMode		int
	DECLARE	@intAuditMode		int
	DECLARE	@intTrackChanges	int

	SET 	@intEmployersID		= 24
	SET		@intJobsID 			= 936
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET	@intFileLoadLogID = @intLogLoadID

SET @varStoredProc = 'sp_JobLogic_Northside_C18_834_Humana_Medical'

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
										@varISA06 = '01-0278678', 
										@varISA07 = '01', 
										@varISA08 = '049944143', 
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
										@varGS02 = '01-0278678', 
										@varGS03 = '049944143', 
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
EXEC sp_834_InsertBGN					@intEmployersID, @intJobsID, @intLogLoadID, @intTestMode, 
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


EXEC sp_dp_LogDataProcessorState 		@intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg		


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
/*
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
*/

/*******************
	1000 A - Sponsor Name
*******************/
SET @varLogMsg = '834 Loop 1000 Mapping'

EXEC sp_834_InsertN1_1000A_SponsorName	@intEmployersID, @intJobsID, @intLogLoadID, @intTestMode, 
										'P5', 			--@varN101, 
										'NISD', 		--@varN102, 
										'ZZ', 			--@varN103, 
										'74-6015904', 		--@varN104, 
										@numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID
	
									
/*******************
	1000 B - Payer Name
*******************/
EXEC sp_834_InsertN1_1000B_PayerName	@intEmployersID, @intJobsID, @intLogLoadID, @intTestMode, 
										'IN', 			--@varN101, 
										'Humana',	--@varN102, 
										'FI',			--@varN103, 
										'610647538',		--@varN104, 
										@numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID
					

/*******************
	1000 C - TPA / Broker Name
*******************/
EXEC @num1000C = sp_834_InsertN1_1000C_TPABrokerName	@intEmployersID, @intJobsID, @intLogLoadID, @intTestMode, 
														'TV',			--@varN101, 
														'UNUMPROVIDENT CAMPUS',	--@varN102, 
														'FI',			--@varN103, 
														'01-0278678',		--@varN104, 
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

SET @varLogMsg = '834 Pre Track Changes Job Logic start'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1

/*************************************************************************
	Pre track changes Job Logic  (normally all custom logic done HERE)
*************************************************************************/
SET @varLogMsg = '834 Pre Track Changes Job Logic'

SET @varLogMsg = ' DataOut834REF Update - REF 02 UserName ZZ'

/**********************************************************
	TD #92781 - Blank out SSN when UserName is null - TAB
**********************************************************/

UPDATE	DataOut834REF
SET	REF02_Reference_Ident =	null
FROM	DataOut834REF DO
INNER JOIN DataOutSingleBAFFEmployees BAFFEM
	ON	BAFFEM.[mapJobsID] 	= 	DO.[mapJobsID]
	AND BAFFEM.[PersonsID]  =	DO.[PersonsID] 
INNER JOIN Persons50 P
	ON	P.[PersonsID]		=	DO.[PersonsID]
	AND P.[mapJobsID]		=	DO.[mapJobsID]
WHERE	 DO.[mapJobsID] = @intJobsID AND DO.[REF01_Reference_Ident_Qual] = 'ZZ' AND UserName IS NULL

/**********************************************************
	TD #3786 - add partial UserName to Loop 2000 - TAB
**********************************************************/


UPDATE	DataOut834REF
SET	REF02_Reference_Ident=	substring(P.[UserName],charindex('#',P.[UserName]) +1, len(P.[UserName]))--P.[UserName]
FROM	DataOut834REF DO
INNER JOIN DataOutSingleBAFFEmployees BAFFEM
	ON	BAFFEM.[mapJobsID] 	= 	DO.[mapJobsID]
	AND BAFFEM.[PersonsID]  =	DO.[PersonsID] 
INNER JOIN Persons50 P
	ON	P.[PersonsID]		=	DO.[PersonsID]
	AND P.[mapJobsID]		=	DO.[mapJobsID]
WHERE	DO.[mapJobsID] = @intJobsID AND P.[UserName] LIKE ('NISD#%') AND DO.[REF01_Reference_Ident_Qual] = 'ZZ'



SET @varLogMsg = 'DataOut834REF Update - REF 02 1st part'

UPDATE	DataOut834REF
SET	REF02_Reference_Ident=	
		CASE  
			WHEN (DO.OptionBAFFCode = '10' and DO.ProductBAFFCode IN ('1','72'))	THEN '662956+01FINSISD3+'	-- 1/10 or 72/10 
			WHEN (DO.OptionBAFFCode = '11' and DO.ProductBAFFCode IN ('1','72'))	THEN '662956+01FINSISD9+'	-- 1/11 or 72/11 
			WHEN (DO.OptionBAFFCode = '12' and DO.ProductBAFFCode IN ('1','72'))	THEN '662956+01FINSISD8+' 	-- 1/12 or 72/12
			-- WHEN (DO.OptionBAFFCode = '14' and DO.ProductBAFFCode = '72')			THEN '662956+01FINSISD7+'	-- 72/14 - TD#3786 - TAB
			WHEN (DO.OptionBAFFCode = '16' and DO.ProductBAFFCode = '1')			THEN '662956+01FINSISD7+' 	-- 1/16
			WHEN (DO.OptionBAFFCode = '16' and DO.ProductBAFFCode = '72')			THEN '662956+01FINSIS10+'	-- 72/16
			WHEN (DO.OptionBAFFCode = '17' and DO.ProductBAFFCode = '1')			THEN '662956+01FINSIS10+' 	-- 1/17
			WHEN (DO.OptionBAFFCode = '18' and DO.ProductBAFFCode IN ('1','72'))	THEN '662956+01FINSIS11+' 	-- 1/18 or 72/18
			WHEN (DO.OptionBAFFCode = '20' and DO.ProductBAFFCode IN ('1','72'))	THEN '662956+01FINSIS12+' 	-- 1/20 or 72/20
			WHEN (DO.OptionBAFFCode = '22' and DO.ProductBAFFCode IN ('1','72'))	THEN '662956+01FINSIS13+' 	-- 1/22 or 72/22
			WHEN (DO.OptionBAFFCode = '24' and DO.ProductBAFFCode IN ('1','72'))	THEN '662956+01FINSEHDH+' 	-- 1/24 or 72/24
			WHEN (DO.OptionBAFFCode = '26' and DO.ProductBAFFCode IN ('1','72'))	THEN '662956+01FINSEHDC+' 	-- 1/26 or 72/26
			
			WHEN (DO.OptionBAFFCode = '12' and DO.ProductBAFFCode = '2')			THEN '662956+03CR3VNISD+' 	-- 2/12
			WHEN (DO.OptionBAFFCode = '13' and DO.ProductBAFFCode = '2')			THEN '662956+03CR3VNSI4+' 	-- 2/13			
			WHEN (DO.OptionBAFFCode = '14' and DO.ProductBAFFCode = '2')			THEN '662956+03CR3VNSI1+' 	-- 2/14
			WHEN (DO.OptionBAFFCode = '15' and DO.ProductBAFFCode = '2')			THEN '662956+03CR3VNSI2+' 	-- 2/15			
			WHEN (DO.OptionBAFFCode = '16' and DO.ProductBAFFCode = '2')			THEN '662956+03CR3VNSI3+' 	-- 2/16
			
			-- Adding Product 73
			WHEN (DO.OptionBAFFCode = '1' and DO.ProductBAFFCode = '73')			THEN '662956+03CR3VNISD+' 	-- 73/1
			WHEN (DO.OptionBAFFCode = '4' and DO.ProductBAFFCode = '73')			THEN '662956+03CR3VNSI4+' 	-- 73/4
			WHEN (DO.OptionBAFFCode = '7' and DO.ProductBAFFCode = '73')			THEN '662956+03CR3VNSI1+' 	-- 73/7
			WHEN (DO.OptionBAFFCode = '10' and DO.ProductBAFFCode = '73')			THEN '662956+03CR3VNSI2+' 	-- 73/10
			WHEN (DO.OptionBAFFCode = '13' and DO.ProductBAFFCode = '73')			THEN '662956+03CR3VNSI3+' 	-- 73/13

			WHEN (DO.OptionBAFFCode = '4' and DO.ProductBAFFCode = '3')				THEN '662956+60CR6VNSI1+' 	-- 3/4
			
			WHEN (DO.OptionBAFFCode = '1' and DO.ProductBAFFCode = '74')			THEN '662956+60CR6VNSI1+' 	-- 74/1
			
			
			ELSE '239534+001+'						-- 13
		END 
FROM	DataOut834REF DO
INNER JOIN DataOutSingleBAFFEmployees BAFFEM
	ON	BAFFEM.[mapJobsID] 	= 	DO.[mapJobsID]
	AND BAFFEM.[PersonsID]  =	DO.[PersonsID] 
WHERE	DO.[mapJobsID] = @intJobsID
	AND	DO.mapSegmentID = 50
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1



SET @varLogMsg = 'DataOut834REF Update - REF 02 2nd part - TEMP Table'

create table #tREF
(
	RecordID int,
	PayCycleID varchar(50),
	ProductBAFFCode varchar(50),
	OptionBAFFCode varchar(50),
    OrgField5 varchar(100)
	
)
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1

SET @varLogMsg = 'DataOut834REF Update - REF 02 2nd part - POP TEMP Table'

INSERT INTO #tREF (RecordID, PayCycleID,ProductBAFFCode,OptionBAFFCode,OrgField5)
SELECT DO.RecordID, CPC.[EmployerKey] , DO.ProductBAFFCode, DO.OptionBAFFCode, BAFFEM.OrgField5
FROM 	DataOut834REF DO  
  		INNER JOIN DataOutSingleBAFFEmployees BAFFEM  
   			ON BAFFEM.[mapJobsID]  =  DO.[mapJobsID]  
   			AND BAFFEM.[PersonsID]  = DO.[PersonsID]  
		INNER JOIN camPayCycle CPC
			ON 	BAFFEM.[PayCycleID] = CPC.[EmployerKey]
WHERE 	DO.[mapJobsID] 		= @intJobsID  
AND 	DO.[mapSegmentID] 	= 50  
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1

SET @varLogMsg = 'DataOut834REF Update - REF 02 2nd part - POP REF02_Reference_Ident'

UPDATE	DO
SET 	REF02_Reference_Ident = REF02_Reference_Ident + car.ClassNumber
FROM 	DataOut834REF DO  
		INNER JOIN #tREF t
			on t.RecordID = DO.RecordID
		INNER JOIN carNorthsideC18ClassNumbers car
			ON car.ProductID 	= t.ProductBAFFCode
			AND car.OptionID 	= t.OptionBAFFCode
			AND car.OrgField5 	= t.OrgField5
			AND car.PayCycle 	= t.[PayCycleID]
WHERE 	DO.[mapJobsid] 	= @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1

DROP TABLE #tREF


/************************************************************
TD #3821 - adding VLC product - TAB
Force REF02 Value for AG Loop
************************************************************/
Update	DataOut834REF
SET		REF02_Reference_Ident = '66295621VLCHM250071', REF03_Description = null
FROM	DataOut834REF DO
INNER JOIN Persons50 P
	ON	P.[PersonsID]		=	DO.[PersonsID]
	AND P.[mapJobsID]		=	DO.[mapJobsID]
Where	DO.[mapJobsID]		=	@intJobsID 
AND		DO.[mapdmtableid]	=	386
AND		P.[UserName]		IS NOT Null

/***********************************************************
TD #92781 - TAB - 06/14/2010
Don't add VLC/AG Loop if Campus UserName is Null


RWC Mods - replaced ErrorFlag with IncludeInFile  - 6/22/2010
***********************************************************/

Update	DataOut834HD
SET		IncludeInFile = '77'
FROM	DAtaOut834HD DO
INNER JOIN Persons50 P
	ON	P.[PersonsID]		=	DO.[PersonsID]
	AND P.[UserName]		IS NULL
Where	DO.[HD03_Insurance_Line_Code] = 'AG'

Update	DataOut834REF
SET		IncludeInFile = '77'
FROM	DataOut834REF DO
INNER JOIN Persons50 P
	ON	P.[PersonsID]		=	DO.[PersonsID]
	AND P.[mapJobsID]		=	DO.[mapJobsID]
Where	DO.[mapJobsID] = @intJobsID 
AND		DO.[mapdmtableid] = 386
AND		P.[UserName] IS NULL

Update	DataOut834DTP
SET		IncludeInFile = '77'
FROM	DataOut834DTP DODTP 
INNER JOIN Persons50 P
	ON	P.[PersonsID]		=	DODTP.[PersonsID]
	AND P.[UserName]		IS NULL
Where	DODTP.[mapJobsID] = @intJobsID 
AND MapDMTableID IN ('346','356')


	
/*
UPDATE	DataOut834REF
SET	REF02_Reference_Ident = REF02_Reference_Ident + car.ClassNumber
FROM	DataOut834REF DO
		INNER JOIN DataOutSingleBAFFEmployees BAFFEM
			ON	BAFFEM.[mapJobsID] 	= 	DO.[mapJobsID]
			AND BAFFEM.[PersonsID]  =	DO.[PersonsID] 
		INNER JOIN camPayCycle CPC
			ON 	BAFFEM.[PayCycleID] = CPC.[EmployerKey]
		INNER JOIN carNorthsideC18ClassNumbers car
			ON car.ProductID = DO.ProductBAFFCode
			AND car.OptionID = DO.OptionBAFFCode
			AND car.OrgField5 = BAFFEM.OrgField5
			AND car.PayCycle = CPC.[EmployerKey]
WHERE	DO.[mapJobsID] = @intJobsID
AND	DO.mapSegmentID = 50
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1
	*/
	
	
/*
-- Update PER07 to 'EM' if PER08 is not NULL. If not, HIPAA validation error.
UPDATE	DataOut834PER
SET	PER07_Comm_Number_Qual = 'EM'
FROM	DataOut834PER DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[PER08_Comm_Number]  is NOT NULL


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg
*/




IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

SET @varLogMsg = '834 Pre Track Changes End'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1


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