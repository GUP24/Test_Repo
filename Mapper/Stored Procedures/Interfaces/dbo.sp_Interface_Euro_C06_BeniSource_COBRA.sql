CREATE PROCEDURE stage.sp_Interface_Euro_C06_BeniSource_COBRA(@intEmployersID as int,
																@intJobsID 		as int)
AS

/******************************************************************
Purpose :   This Proc will process most of the information for Euro BeniSource COBRA pull

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Thuy Bui		12/14/2003

History:	Thuy Bui 		12/14/2003		Created

			Thuy Bui		01/08/2003		Modified
			Version 2004.01
			Added EAP

			Thuy Bui		01/27/2003		Modified
			Need to populate [FLEX] field

			Thuy Bui		02/03/2003		Modified
			Need to format [FLEX] field to "9999.99"

			Thuy Bui		04/06/2004		Modified
			6.2.6.	Note special scenarios:
			6.2.6.2.	On the Secondary Record Benefit Plan Assignment Record Type 3: 
						If the PQB is a single dependent (e.g. Overage Dependent or Ex-Spouse without 
						children), then the coverage code for Elig_1, Elig_2 and/or Elig_3 should be ‘A’.
			6.2.6.3.	On the Secondary Record Benefit Plan Assignment Record Type 3: 
						If the PQB is an Ex-Spouse who will be taking one child, then the coverage code 
						for Elig_1, Elig_2 and/or Elig_3 should be ‘B’. 
						If the Ex-Spouse is taking more than 1 child, then the coverage code for Elig_1, 
						Elig_2 and/or Elig_3 should be ‘C’.

			Thuy Bui		05/04/2004		Modified
			Need to add a separate record for EAP to DataOutEuroC06BeniSourceCOBRABenefitPlan

			Thuy Bui		05/11/2004		Modified
			Connie Chang <cchang>, 5/6/2004:  I have updated the logic for the LOSS_OF_C date:
			This date should be the CoverageEndDate plus one day.  This date should be the same for all 
			product/options except for EAP (product id =29).
			If EAP is going to be reported, then it will need to be on a separate type 1 and type 3 
			records.

			Thuy Bui		05/26/2004		Modified
			Added fields ELIG_DATE1, ..., ELIG_DATE5 to fields 68 ... 72

			Thuy Bui		07/09/2004		Modified
			Added FAST_FORWARD to cursor creation

			Thuy Bui		07/16/2004		Modified
			Clean up & correction

			Nathan Johnson		07/30/2004		Modified
			TD #1269.  Changed mappings for fields 68-72 on DataOutEuroC06BeniSourceCOBRABenefitPlan
			to be nulls.
*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)

DECLARE @intTestMode			int
DECLARE @intNextYearMode		int
DECLARE @intTrackChanges		int

DECLARE @varLSServerName		varchar(255)
DECLARE @varLSDatabaseName		varchar(255)
DECLARE @intLSCurrentDatabase	int
DECLARE @intLSServerAddressesID	int
DECLARE @varLSPrefix			varchar(500)

DECLARE @intLogLoadID			int
DECLARE @intCampusEmployersID	int

DECLARE @varSQL					varchar(8000)

DECLARE	@intTableRecordIDMed	int
DECLARE	@intTableRecordIDDent	int
DECLARE	@intTableRecordIDVis	int
DECLARE	@intTableRecordIDFSA	int
DECLARE	@intTableRecordIDEAP	int

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	SET @intEmployersID 		= 45
	SET @intJobsID 				= 444
*/

SET NOCOUNT ON


/*************************************************************************
TEST MODE - Next Year Mode
See if we are supposed to be running in Test Mode -
	TestMode = 1 		- Do not update Campus in Test Mode
	NextYearMode = 1 	- Pull from Next Year Tables
	TrackChanges = 1 	- Perform Change Detection
*************************************************************************/
--Set the Defaults for these Vars
exec sp_get_Job_Prefs	@intEmployersID, 
						@intJobsID,
						@intTestMode 		OUTPUT,
						@intNextYearMode	OUTPUT,
						@intTrackChanges	OUTPUT
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 2
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
LOG LOAD ID
Get the Next LogLoad ID
*************************************************************************/
--Get the Next LogLoad ID
EXEC @intLogLoadID = sp_LogLoad_NoSelect	@intEmployersID, 
											@intJobsID, 
											NULL, 
											NULL, 
											NULL, 
											NULL
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 3
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
CLEAR MAP ERROR'S TABLE
Clear the mapErrors Table with the same JobsID
*************************************************************************/
DELETE 	mapErrors
WHERE 	mapJobsID = @intJobsID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 4
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
LINKED SERVER
Get the Linked Server Info and Link the Server
Get the Prefix to append to the TableName in the rest of this sp
*************************************************************************/
exec sp_Util_AddLinkServer  @intJobsID, DEFAULT, @varLSServerName OUTPUT, @varLSDatabaseName OUTPUT, @intLSCurrentDatabase OUTPUT, @intLSServerAddressesID OUTPUT

exec sp_Util_AddLinkedServer_WithReturn @intEmployersID,
										@intJobsID,
										@varLSPrefix OUTPUT

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 5
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
GET CAMPUS TABLES
*************************************************************************/
exec sp_get_BAFF_CampusConfigTables	@intEmployersID, 
									@intJobsID,
									@varLSPrefix,
									@intCampusEmployersID OUTPUT
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 6
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
GET BAFF STANDARD TABLES
Extract the BAFF Standard Tables From Campus
*************************************************************************/
exec sp_get_BAFF_Standard_Tables	@intEmployersID, 
									@intJobsID,
									@intLogLoadID,
									@varLSPrefix,
									@intNextYearMode,
									@intCampusEmployersID

exec sp_dt_Out_GetCampusCOBRATables	@intEmployersID, 
									@intJobsID, 
									@intLogLoadID

--Move the Data from Campus to ...45 Tables
exec sp_get_Mapper50_Tables			@intEmployersID,
									@intJobsID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 7
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information to the CLIENT SPECIFIC TABLES
*************************************************************************/
exec sp_DATAOUT_Euro_C06_BeniSource_COBRA	@intEmployersID, 
											@intJobsID,
											@intLogLoadID
									
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 8
		GOTO 	ERRORHANDLER
	END


--Purge the data for the load
DELETE
FROM	DataOutEuroC06BeniSourceCOBRAPQBOnly
WHERE	mapJobsID = @intJobsID


/************************************************************
		Insert the PERSON Data into  -- DataOutEuroC06BeniSourceCOBRAPQBOnly --
************************************************************/
INSERT	INTO DataOutEuroC06BeniSourceCOBRAPQBOnly(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		--[RecordID],
		[PersonsID],
		[SubscriberMapperID],
		[IsSubscriber],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[SSN],
		-- [CONTROL],
		[LAST],
		[FIRST],
		[MID],
		[COCODE],
		-- [CO_BRCD],
		[SEX],
		-- [TITLE],
		[RELATION],
		-- [FAM_SSN],
		[DOB],
		[LOSS_OF_C],
		[EVENT_DATE],
		[QUAL_EVENT],
		[ADDRESS],
		[CITY],
		[STATE],
		[ZIP],
		-- [FIELD20],
		-- [FIELD21],
		-- [FIELD22],
		-- [FIELD23],
		-- [FIELD24],
		-- [FIELD25],
		-- [FIELD26],
		-- [FIELD27],
		-- [FIELD28],
		-- [FIELD29],
		-- [FIELD30],
		-- [FIELD31],
		-- [FIELD32],
		-- [FIELD33],
		-- [FIELD34],
		-- [FIELD35],
		-- [FIELD36],
		-- [FIELD37],
		-- [FIELD38],
		-- [FIELD39],
		[NOTE_DATE],
		[QUAL_ADD2],
		-- [FIELD42],
		-- [FIELD43],
		-- [FIELD44],
		-- [FIELD45],
		-- [FIELD46],
		-- [FIELD47],
		-- [FIELD48],
		-- [FIELD49],
		-- [FIELD50],
		-- [FIELD51],
		-- [FIELD52],
		-- [FIELD53],
		-- [FIELD54],
		-- [FIELD55],
		-- [FIELD56],
		-- [FIELD57],
		-- [FIELD58],
		[HIRE_DATE],
		-- [FIELD60],
		-- [FIELD61],
		-- [FIELD62],
		-- [FIELD63],
		-- [FIELD64],
		-- [FIELD65],
		-- [FIELD66],
		-- [FIELD67],
		-- [FIELD68],
		-- [FIELD69],
		-- [FIELD70],
		-- [FIELD71],
		-- [FIELD72],
		-- [FIELD73],
		-- [FIELD74],
		-- [FIELD75],
		-- [FIELD76],
		[FIELD77],
		[FIELD78],
		[FIELD79],
		-- [FIELD80],
		-- [FIELD81],
		-- [FIELD82],
		-- [FIELD83],
		-- [FIELD84],
		-- [FIELD85],
		-- [FIELD86],
		-- [FIELD87],
		-- [FIELD88],
		-- [FIELD89],
		-- [FIELD90],
		-- [FIELD91],
		-- [FIELD92],
		-- [FIELD93],
		-- [FIELD94],
		-- [FIELD95],
		-- [FIELD96],
		-- [FIELD97],
		-- [FIELD98],
		-- [FIELD99],
		-- [FIELD100],
		-- [FIELD101],
		-- [FIELD102],
		-- [FIELD103],
		-- [FIELD104],
		-- [ProductBAFFCode],
		-- [OptionBAFFCode],
		-- [CoverageLevelBAFFCode],
		-- [AdditionalInformation],
		-- [CampusProductsID],
		-- [CampusOptionsID],
		-- [CampuseeCoverageLevelsID],
		-- [ProcessOrder],
		[IncludeInFile],
		[ArchiveData],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT 	DISTINCT
				@intEmployersID,                                               		-- [mapEmployersID]
				@intJobsID,                                                    		-- [mapJobsID]
				@intLogLoadID,                                             			-- [mapFileLoadLogID]
				--RecordID,                                                    		 -- [RecordID]
				DO.[PersonsID],                                                    -- [PersonsID]
				DO.[SubscriberMapperID],                                           -- [SubscriberMapperID]
				DO.[IsSubscriber],                                                 -- [IsSubscriber]
				DO.[PersonsMapperID],                                              -- [PersonsMapperID]
				DO.[DependentsMapperID],                                           -- [DependentsMapperID]
				DO.[MapperID],                                                     -- [MapperID]
				DO.[SSN],                                                          -- [SSN]
				-- DO.[CONTROL],                                                      -- [CONTROL]
				DO.[LAST],                                                         -- [LAST]
				DO.[FIRST],                                                        -- [FIRST]
				DO.[MID],                                                          -- [MID]
				DO.[COCODE],                                                       -- [COCODE]
				-- DO.[CO_BRCD],                                                      -- [CO_BRCD]
				DO.[SEX],                                                          -- [SEX]
				-- DO.[TITLE],                                                        -- [TITLE]
				DO.[RELATION],                                                     -- [RELATION]
				-- DO.[FAM_SSN],                                                      -- [FAM_SSN]
				DO.[DOB],                                                          -- [DOB]
				DO.[LOSS_OF_C],                                                    -- [LOSS_OF_C]
				DO.[EVENT_DATE],                                                   -- [EVENT_DATE]
				DO.[QUAL_EVENT],                                                   -- [QUAL_EVENT]
				DO.[ADDRESS],                                                      -- [ADDRESS]
				DO.[CITY],                                                         -- [CITY]
				DO.[STATE],                                                        -- [STATE]
				DO.[ZIP],                                                          -- [ZIP]
				-- DO.[FIELD20],                                                      -- [FIELD20]
				-- DO.[FIELD21],                                                      -- [FIELD21]
				-- DO.[FIELD22],                                                      -- [FIELD22]
				-- DO.[FIELD23],                                                      -- [FIELD23]
				-- DO.[FIELD24],                                                      -- [FIELD24]
				-- DO.[FIELD25],                                                      -- [FIELD25]
				-- DO.[FIELD26],                                                      -- [FIELD26]
				-- DO.[FIELD27],                                                      -- [FIELD27]
				-- DO.[FIELD28],                                                      -- [FIELD28]
				-- DO.[FIELD29],                                                      -- [FIELD29]
				-- DO.[FIELD30],                                                      -- [FIELD30]
				-- DO.[FIELD31],                                                      -- [FIELD31]
				-- DO.[FIELD32],                                                      -- [FIELD32]
				-- DO.[FIELD33],                                                      -- [FIELD33]
				-- DO.[FIELD34],                                                      -- [FIELD34]
				-- DO.[FIELD35],                                                      -- [FIELD35]
				-- DO.[FIELD36],                                                      -- [FIELD36]
				-- DO.[FIELD37],                                                      -- [FIELD37]
				-- DO.[FIELD38],                                                      -- [FIELD38]
				-- DO.[FIELD39],                                                      -- [FIELD39]
				DO.[NOTE_DATE],                                                    -- [NOTE_DATE]
				DO.[QUAL_ADD2],                                                    -- [QUAL_ADD2]
				-- DO.[FIELD42],                                                      -- [FIELD42]
				-- DO.[FIELD43],                                                      -- [FIELD43]
				-- DO.[FIELD44],                                                      -- [FIELD44]
				-- DO.[FIELD45],                                                      -- [FIELD45]
				-- DO.[FIELD46],                                                      -- [FIELD46]
				-- DO.[FIELD47],                                                      -- [FIELD47]
				-- DO.[FIELD48],                                                      -- [FIELD48]
				-- DO.[FIELD49],                                                      -- [FIELD49]
				-- DO.[FIELD50],                                                      -- [FIELD50]
				-- DO.[FIELD51],                                                      -- [FIELD51]
				-- DO.[FIELD52],                                                      -- [FIELD52]
				-- DO.[FIELD53],                                                      -- [FIELD53]
				-- DO.[FIELD54],                                                      -- [FIELD54]
				-- DO.[FIELD55],                                                      -- [FIELD55]
				-- DO.[FIELD56],                                                      -- [FIELD56]
				-- DO.[FIELD57],                                                      -- [FIELD57]
				-- DO.[FIELD58],                                                      -- [FIELD58]
				DO.[HIRE_DATE],                                                    -- [HIRE_DATE]
				-- DO.[FIELD60],                                                      -- [FIELD60]
				-- DO.[FIELD61],                                                      -- [FIELD61]
				-- DO.[FIELD62],                                                      -- [FIELD62]
				-- DO.[FIELD63],                                                      -- [FIELD63]
				-- DO.[FIELD64],                                                      -- [FIELD64]
				-- DO.[FIELD65],                                                      -- [FIELD65]
				-- DO.[FIELD66],                                                      -- [FIELD66]
				-- DO.[FIELD67],                              -- [FIELD67]
				-- DO.[FIELD68],                                                      -- [FIELD68]
				-- DO.[FIELD69],                                                      -- [FIELD69]
				-- DO.[FIELD70],                                                      -- [FIELD70]
				-- DO.[FIELD71],                                                      -- [FIELD71]
				-- DO.[FIELD72],                                                      -- [FIELD72]
				-- DO.[FIELD73],                                                      -- [FIELD73]
				-- DO.[FIELD74],                                                      -- [FIELD74]
				-- DO.[FIELD75],                                                      -- [FIELD75]
				-- DO.[FIELD76],                                                      -- [FIELD76]
				DO.[FIELD77],                                                      -- [FIELD77]
				DO.[FIELD78],                                                      -- [FIELD78]
				DO.[FIELD79],                                                      -- [FIELD79]
				-- DO.[FIELD80],                                                      -- [FIELD80]
				-- DO.[FIELD81],                                                      -- [FIELD81]
				-- DO.[FIELD82],                                                      -- [FIELD82]
				-- DO.[FIELD83],                                                      -- [FIELD83]
				-- DO.[FIELD84],                                                      -- [FIELD84]
				-- DO.[FIELD85],                                                      -- [FIELD85]
				-- DO.[FIELD86],                                                      -- [FIELD86]
				-- DO.[FIELD87],                                                      -- [FIELD87]
				-- DO.[FIELD88],                                                      -- [FIELD88]
				-- DO.[FIELD89],                                                      -- [FIELD89]
				-- DO.[FIELD90],                                                      -- [FIELD90]
				-- DO.[FIELD91],                                                      -- [FIELD91]
				-- DO.[FIELD92],                                                      -- [FIELD92]
				-- DO.[FIELD93],                                                      -- [FIELD93]
				-- DO.[FIELD94],                                                      -- [FIELD94]
				-- DO.[FIELD95],                                                      -- [FIELD95]
				-- DO.[FIELD96],                                                      -- [FIELD96]
				-- DO.[FIELD97],                                                      -- [FIELD97]
				-- DO.[FIELD98],                                                      -- [FIELD98]
				-- DO.[FIELD99],                                                      -- [FIELD99]
				-- DO.[FIELD100],                                                     -- [FIELD100]
				-- DO.[FIELD101],                                                     -- [FIELD101]
				-- DO.[FIELD102],                                                     -- [FIELD102]
				-- DO.[FIELD103],                                                     -- [FIELD103]
				-- DO.[FIELD104],                                                     -- [FIELD104]
				-- DO.[ProductBAFFCode],                                              -- [ProductBAFFCode]
				-- DO.[OptionBAFFCode],                                               -- [OptionBAFFCode]
				-- DO.[CoverageLevelBAFFCode],                                        -- [CoverageLevelBAFFCode]
				-- DO.[AdditionalInformation],                                        -- [AdditionalInformation]
				-- DO.[CampusProductsID],                                             -- [CampusProductsID]
				-- DO.[CampusOptionsID],                                              -- [CampusOptionsID]
				-- DO.[CampuseeCoverageLevelsID],                                     -- [CampuseeCoverageLevelsID]
				-- DO.[ProcessOrder],                                                 -- [ProcessOrder]
				DO.[IncludeInFile],                                                	-- [IncludeInFile]
				DO.[ArchiveData],                                                  	-- [ArchiveData]
				NULL,                                                           	-- [ErrorFlag]
				NULL																-- [ActionFlag]

		FROM 	DataOutEuroC06BeniSourceCOBRAPQB AS DO
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ErrorFlag] IS NULL
		)


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 11
		GOTO 	ERRORHANDLER
	END


DELETE
FROM	DataOutEuroC06BeniSourceCOBRABenefitPlan
WHERE	mapJobsID = @intJobsID


/************************************************************
		Insert the PERSON Data into  -- DataOutEuroC06BeniSourceCOBRABenefitPlan --
************************************************************/
INSERT	INTO DataOutEuroC06BeniSourceCOBRABenefitPlan(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		--[RecordID],
		[PersonsID],
		[SubscriberMapperID],
		[IsSubscriber],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[SSN],
		-- [FIELD2],
		-- [FIELD3],
		-- [FIELD4],
		-- [FIELD5],
		-- [FIELD6],
		-- [FIELD7],
		-- [FIELD8],
		-- [FIELD9],
		-- [RELATION],
		-- [FIELD11],
		-- [FIELD12],
		-- [FIELD13],
		-- [FIELD14],
		-- [FIELD15],
		-- [FIELD16],
		-- [FIELD17],
		-- [FIELD18],
		-- [FIELD19],
		-- [FIELD20],
		-- [FIELD21],
		[PLAN_1],
		[ELIG_1],
		[PLAN_2],
		[ELIG_2],
		[PLAN_3],
		[ELIG_3],
		[PLAN_4],
		[ELIG_4],
		[PLAN_5],
		[ELIG_5],
		-- [PLAN_6],
		-- [ELIG_6],
		-- [PLAN_7],
		-- [ELIG_7],
		-- [PLAN_8],
		-- [ELIG_8],
		-- [PLAN_9],
		-- [ELIG_9],
		-- [FIELD40],
		-- [FIELD41],
		-- [FIELD42],
		[FLEX],
		-- [FIELD44],
		-- [FIELD45],
		-- [FIELD46],
		-- [FIELD47],
		-- [FIELD48],
		-- [FIELD49],
		-- [FIELD50],
		-- [FIELD51],
		-- [FIELD52],
		-- [FIELD53],
		-- [FIELD54],
		-- [FIELD55],
		-- [FIELD56],
		-- [FIELD57],
		-- [FIELD58],
		-- [FIELD59],
		-- [FIELD60],
		-- [FIELD61],
		-- [FIELD62],
		-- [FIELD63],
		-- [FIELD64],
		-- [FIELD65],
		-- [FIELD66],
		-- [FIELD67],
		-- [FIELD68],
		-- [FIELD69],
		-- [FIELD70],
		-- [FIELD71],
		-- [FIELD72],
		-- [FIELD73],
		-- [FIELD74],
		-- [FIELD75],
		-- [FIELD76],
		-- [FIELD77],
		-- [FIELD78],
		-- [FIELD79],
		-- [FIELD80],
		-- [FIELD81],
		-- [FIELD82],
		-- [FIELD83],
		-- [FIELD84],
		-- [FIELD85],
		-- [FIELD86],
		-- [FIELD87],
		-- [FIELD88],
		-- [FIELD89],
		-- [FIELD90],
		-- [FIELD91],
		-- [FIELD92],
		-- [FIELD93],
		-- [FIELD94],
		-- [FIELD95],
		-- [FIELD96],
		-- [FIELD97],
		-- [FIELD98],
		-- [FIELD99],
		-- [FIELD100],
		-- [FIELD101],
		-- [FIELD102],
		-- [FIELD103],
		-- [FIELD104],
		-- [ProductBAFFCode],
		-- [OptionBAFFCode],
		-- [CoverageLevelBAFFCode],
		-- [AdditionalInformation],
		[ProductBAFFCode1],
		[ProductBAFFCode2],
		[ProductBAFFCode3],
		[OptionBAFFCode1],
		[OptionBAFFCode2],
		[OptionBAFFCode3],
		[CoverageLevelBAFFCode1],
		[CoverageLevelBAFFCode2],
		[CoverageLevelBAFFCode3],
		[ProductBAFFCode19],
		[OptionBAFFCode19],
		[CoverageLevelBAFFCode19],
		[ProductBAFFCode29],
		[OptionBAFFCode29],
		[CoverageLevelBAFFCode29],
		-- [CampusProductsID],
		-- [CampusOptionsID],
		-- [CampuseeCoverageLevelsID],
		-- [ProcessOrder],
		[IncludeInFile],
		[ArchiveData],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT 	DISTINCT
				@intEmployersID,                                               		-- [mapEmployersID]
				@intJobsID,                                                    		-- [mapJobsID]
				@intLogLoadID,                                             			-- [mapFileLoadLogID]
				--RecordID,                                                     	-- [RecordID]
				DOPQB.[PersonsID],                                                    -- [PersonsID]
				DOPQB.[SubscriberMapperID],                                           -- [SubscriberMapperID]
				DOPQB.[IsSubscriber],                                                 -- [IsSubscriber]
				DOPQB.[PersonsMapperID],                                              -- [PersonsMapperID]
				DOPQB.[DependentsMapperID],                                           -- [DependentsMapperID]
				DOPQB.[MapperID],                                                     -- [MapperID]
				DOPQB.[SSN],                                                          -- [SSN]
				-- DOPQB.[FIELD2],                                                       -- [FIELD2]
				-- DOPQB.[FIELD3],                                                       -- [FIELD3]
				-- DOPQB.[FIELD4],                                                       -- [FIELD4]
				-- DOPQB.[FIELD5],                                                       -- [FIELD5]
				-- DOPQB.[FIELD6],                                                       -- [FIELD6]
				-- DOPQB.[FIELD7],                                                       -- [FIELD7]
				-- DOPQB.[FIELD8],                                                       -- [FIELD8]
				-- DOPQB.[FIELD9],                                                       -- [FIELD9]
				-- Null,                                                     			  -- [RELATION]
				-- DOPQB.[FIELD11],                                                      -- [FIELD11]
				-- DOPQB.[FIELD12],                                                      -- [FIELD12]
				-- DOPQB.[FIELD13],                                                      -- [FIELD13]
				-- DOPQB.[FIELD14],                                                      -- [FIELD14]
				-- DOPQB.[FIELD15],                                                      -- [FIELD15]
				-- DOPQB.[FIELD16],                                                      -- [FIELD16]
				-- DOPQB.[FIELD17],                                                      -- [FIELD17]
				-- DOPQB.[FIELD18],                                                      -- [FIELD18]
				-- DOPQB.[FIELD19],                                                      -- [FIELD19]
				-- DOPQB.[FIELD20],                                                      -- [FIELD20]
				-- DOPQB.[FIELD21],                                                      -- [FIELD21]
				DOPQB.[PLAN_1],                                                       -- [PLAN_1]
				DOPQB.[ELIG_1],                                                       -- [ELIG_1]
				DOPQB.[PLAN_2],                                                       -- [PLAN_2]
				DOPQB.[ELIG_2],                                                       -- [ELIG_2]
				DOPQB.[PLAN_3],                                                       -- [PLAN_3]
				DOPQB.[ELIG_3],                                                       -- [ELIG_3]
				DOPQB.[PLAN_4],                                                       -- [PLAN_4]
				DOPQB.[ELIG_4],                                                       -- [ELIG_4]
				DOPQB.[PLAN_5],                                                       -- [PLAN_5]
				DOPQB.[ELIG_5],                                                       -- [ELIG_5]
				-- DOPQB.[PLAN_6],                                                       -- [PLAN_6]
				-- DOPQB.[ELIG_6],                                                       -- [ELIG_6]
				-- DOPQB.[PLAN_7],                                                       -- [PLAN_7]
				-- DOPQB.[ELIG_7],                                                       -- [ELIG_7]
				-- DOPQB.[PLAN_8],                                                       -- [PLAN_8]
				-- DOPQB.[ELIG_8],                                                       -- [ELIG_8]
				-- DOPQB.[PLAN_9],                                                       -- [PLAN_9]
				-- DOPQB.[ELIG_9],                                                       -- [ELIG_9]
				-- DOPQB.[FIELD40],                -- [FIELD40]
				-- DOPQB.[FIELD41],                                                      -- [FIELD41]
				-- DOPQB.[FIELD42],                                                      -- [FIELD42]
				CASE
					WHEN DOPQB.[FLEX] IS NULL THEN NULL
					ELSE CAST(CAST(LEFT(DOPQB.[FLEX], 7) AS decimal(7, 2)) AS varchar)
				END,                                                         			-- [FLEX]
				-- DOPQB.[FIELD44],                                                      -- [FIELD44]
				-- DOPQB.[FIELD45],                                                      -- [FIELD45]
				-- DOPQB.[FIELD46],                                                      -- [FIELD46]
				-- DOPQB.[FIELD47],                                                      -- [FIELD47]
				-- DOPQB.[FIELD48],                                                      -- [FIELD48]
				-- DOPQB.[FIELD49],                                                      -- [FIELD49]
				-- DOPQB.[FIELD50],                                                      -- [FIELD50]
				-- DOPQB.[FIELD51],                                                      -- [FIELD51]
				-- DOPQB.[FIELD52],                                                      -- [FIELD52]
				-- DOPQB.[FIELD53],                                                      -- [FIELD53]
				-- DOPQB.[FIELD54],                                                      -- [FIELD54]
				-- DOPQB.[FIELD55],                                                      -- [FIELD55]
				-- DOPQB.[FIELD56],                                                      -- [FIELD56]
				-- DOPQB.[FIELD57],                                                      -- [FIELD57]
				-- DOPQB.[FIELD58],                                                      -- [FIELD58]
				-- DOPQB.[FIELD59],                                                      -- [FIELD59]
				-- DOPQB.[FIELD60],                                                      -- [FIELD60]
				-- DOPQB.[FIELD61],                                                      -- [FIELD61]
				-- DOPQB.[FIELD62],                                                      -- [FIELD62]
				-- DOPQB.[FIELD63],                                                      -- [FIELD63]
				-- DOPQB.[FIELD64],                                                      -- [FIELD64]
				-- DOPQB.[FIELD65],                                                      -- [FIELD65]
				-- DOPQB.[FIELD66],                                                      -- [FIELD66]
				-- DOPQB.[FIELD67],                                                      -- [FIELD67]
				-- DOPQB.[FIELD68],                                                      -- [FIELD68]
				-- DOPQB.[FIELD69],                                                      -- [FIELD69]
				-- DOPQB.[FIELD70],                                                      -- [FIELD70]
				-- DOPQB.[FIELD71],                                                      -- [FIELD71]
				-- DOPQB.[FIELD72],                                                      -- [FIELD72]
				-- DOPQB.[FIELD73],                                                      -- [FIELD73]
				-- DOPQB.[FIELD74],                                                      -- [FIELD74]
				-- DOPQB.[FIELD75],                                                      -- [FIELD75]
				-- DOPQB.[FIELD76],                                                      -- [FIELD76]
				-- DOPQB.[FIELD77],                                                      -- [FIELD77]
				-- DOPQB.[FIELD78],                                                      -- [FIELD78]
				-- DOPQB.[FIELD79],                                                      -- [FIELD79]
				-- DOPQB.[FIELD80],                                                      -- [FIELD80]
				-- DOPQB.[FIELD81],                                                      -- [FIELD81]
				-- DOPQB.[FIELD82],                                                      -- [FIELD82]
				-- DOPQB.[FIELD83],                                          -- [FIELD83]
				-- DOPQB.[FIELD84],                                                      -- [FIELD84]
				-- DOPQB.[FIELD85],                                                      -- [FIELD85]
				-- DOPQB.[FIELD86],                                                      -- [FIELD86]
				-- DOPQB.[FIELD87],                                                      -- [FIELD87]
				-- DOPQB.[FIELD88],                                                      -- [FIELD88]
				-- DOPQB.[FIELD89],                                                      -- [FIELD89]
				-- DOPQB.[FIELD90],                                                      -- [FIELD90]
				-- DOPQB.[FIELD91],                                                      -- [FIELD91]
				-- DOPQB.[FIELD92],                                                      -- [FIELD92]
				-- DOPQB.[FIELD93],                                                      -- [FIELD93]
				-- DOPQB.[FIELD94],                                                      -- [FIELD94]
				-- DOPQB.[FIELD95],                                                      -- [FIELD95]
				-- DOPQB.[FIELD96],                                                      -- [FIELD96]
				-- DOPQB.[FIELD97],                                                      -- [FIELD97]
				-- DOPQB.[FIELD98],                                                      -- [FIELD98]
				-- DOPQB.[FIELD99],                                                      -- [FIELD99]
				-- DOPQB.[FIELD100],                                                     -- [FIELD100]
				-- DOPQB.[FIELD101],                                                     -- [FIELD101]
				-- DOPQB.[FIELD102],                                                     -- [FIELD102]
				-- DOPQB.[FIELD103],                                                     -- [FIELD103]
				-- DOPQB.[FIELD104],                                                     -- [FIELD104]
				-- DOPQB.[ProductBAFFCode],                                              -- [ProductBAFFCode]
				-- DOPQB.[OptionBAFFCode],                                               -- [OptionBAFFCode]
				-- DOPQB.[CoverageLevelBAFFCode],                                        -- [CoverageLevelBAFFCode]
				-- DOPQB.[AdditionalInformation],                                        -- [AdditionalInformation]
				DOPQB.[ProductBAFFCode1],                                             -- [ProductBAFFCode1]
				DOPQB.[ProductBAFFCode2],                                             -- [ProductBAFFCode2]
				DOPQB.[ProductBAFFCode3],                                             -- [ProductBAFFCode3]
				DOPQB.[OptionBAFFCode1],                                              -- [OptionBAFFCode1]
				DOPQB.[OptionBAFFCode2],                                              -- [OptionBAFFCode2]
				DOPQB.[OptionBAFFCode3],                                              -- [OptionBAFFCode3]
				DOPQB.[CoverageLevelBAFFCode1],                                       -- [CoverageLevelBAFFCode1]
				DOPQB.[CoverageLevelBAFFCode2],                                       -- [CoverageLevelBAFFCode2]
				DOPQB.[CoverageLevelBAFFCode3],                                       -- [CoverageLevelBAFFCode3]
				DOPQB.[ProductBAFFCode19],                                            -- [ProductBAFFCode19]
				DOPQB.[OptionBAFFCode19],                                             -- [OptionBAFFCode19]
				DOPQB.[CoverageLevelBAFFCode19],                                      -- [CoverageLevelBAFFCode19]
				DOPQB.[ProductBAFFCode29],                                            -- [ProductBAFFCode19]
				DOPQB.[OptionBAFFCode29],                                             -- [OptionBAFFCode19]
				DOPQB.[CoverageLevelBAFFCode29],                                      -- [CoverageLevelBAFFCode19]
				-- DOPQB.[CampusProductsID],                                             -- [CampusProductsID]
				-- DOPQB.[CampusOptionsID],                                          -- [CampusOptionsID]
				-- DOPQB.[CampuseeCoverageLevelsID],                                     -- [CampuseeCoverageLevelsID]
				-- DOPQB.[ProcessOrder],                                                 -- [ProcessOrder]
				DOPQB.[IncludeInFile],                                                	-- [IncludeInFile]
				DOPQB.[ArchiveData],                                                  	-- [ArchiveData]
				NULL,                                                           		-- [ErrorFlag]
				NULL                                                            		-- [ActionFlag]
		FROM	DataOutEuroC06BeniSourceCOBRAPQB AS DOPQB
		WHERE	DOPQB.[mapJobsID] = @intJobsID
		AND		DOPQB.[ErrorFlag] IS NULL
		)


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 8
		GOTO 	ERRORHANDLER
	END


/************************************************************
		DataOutEuroC06BeniSourceCOBRAFamilyMember
		Update Plan information for product 1
************************************************************/
UPDATE	DOFM
SET		
		[PLAN_1] = 
			CASE
				WHEN CP.[EmployerKey] = '1' THEN CP.[EmployerKey]
				ELSE Null
			END,                                                       	-- [PLAN_1]
		[ELIG_1] = 
			CASE
				WHEN CP.[EmployerKey] = '1' THEN PC.[eeCoverageLevelsID]
				ELSE Null
			END,                                                       	-- [ELIG_1]
		[ProductBAFFCode1] = 
			CASE
				WHEN CP.[EmployerKey] = '1' THEN CP.[EmployerKey]
				ELSE Null
			END,                                                       		-- [ProductBAFFCode1]
		[OptionBAFFCode1] = 
			CASE
				WHEN CP.[EmployerKey] = '1' THEN CO.[EmployerKey]
				ELSE Null
			END,                                                       		-- [OptionBAFFCode1]
		[CoverageLevelBAFFCode1] = 
			CASE
				WHEN CP.[EmployerKey] = '1' THEN PC.[eeCoverageLevelsID]
				ELSE Null
			END                                                       		-- [CoverageLevelBAFFCode2]
FROM	DataOutEuroC06BeniSourceCOBRAFamilyMember AS DOFM
		INNER JOIN PersonCoverage50 		AS 	PC	ON 	PC.[PersonsID] 	= DOFM.[PersonsID]
		INNER JOIN camProducts 				AS 	CP 	ON 	CP.[ProductsID] = PC.[ProductsID]
		INNER JOIN camOptions 				AS 	CO	ON 	CO.[ProductsID] = PC.[ProductsID]
											AND CO.[OptionsID] 	= PC.[OptionsID]
		INNER JOIN Dependents50 			AS 	D 	ON  D.[MapperID] 	= DOFM.[DependentsMapperID]
		INNER JOIN DependentCoverage50 		AS 	DC 	ON 	DC.[DependentsID] = D.[DependentsID]
													AND DC.[PersonsCoverageID] = PC.[PersonsCoverageID]
WHERE	DOFM.[mapJobsID] = @intJobsID
AND		CP.[EmployerKey] = '1'
AND		CO.[OptOutFlag] = 0


/************************************************************
		DataOutEuroC06BeniSourceCOBRAFamilyMember
		Update Plan information for product 2
************************************************************/
UPDATE	DOFM
SET		
		[PLAN_2] =
			CASE
				WHEN CP.[EmployerKey] = '2' THEN CP.[EmployerKey]
				ELSE Null
			END,                                                       	-- [PLAN_2]
		[ELIG_2] = 
			CASE
				WHEN CP.[EmployerKey] = '2' THEN PC.[eeCoverageLevelsID]
				ELSE Null
			END,                                                       	-- [ELIG_2]
		[ProductBAFFCode2] = 
			CASE
				WHEN CP.[EmployerKey] = '2' THEN CP.[EmployerKey]
				ELSE Null
			END,                                                       		-- [ProductBAFFCode2]
		[OptionBAFFCode2] = 
			CASE
				WHEN CP.[EmployerKey] = '2' THEN CO.[EmployerKey]
				ELSE Null
			END,                                                       		-- [OptionBAFFCode2]
		[CoverageLevelBAFFCode2] = 
			CASE
				WHEN CP.[EmployerKey] = '2' THEN PC.[eeCoverageLevelsID]
				ELSE Null
			END                                                       		-- [CoverageLevelBAFFCode3]
FROM	DataOutEuroC06BeniSourceCOBRAFamilyMember AS DOFM
		INNER JOIN PersonCoverage50 		AS 	PC	ON 	PC.[PersonsID] 	= DOFM.[PersonsID]
		INNER JOIN camProducts 				AS 	CP 	ON 	CP.[ProductsID] = PC.[ProductsID]
		INNER JOIN camOptions 				AS 	CO	ON 	CO.[ProductsID] = PC.[ProductsID]
													AND CO.[OptionsID] 	= PC.[OptionsID]
		INNER JOIN Dependents50 			AS 	D 	ON  D.[MapperID] 	= DOFM.[DependentsMapperID]
		INNER JOIN DependentCoverage50 		AS 	DC 	ON 	DC.[DependentsID] = D.[DependentsID]
													AND DC.[PersonsCoverageID] = PC.[PersonsCoverageID]
WHERE	DOFM.[mapJobsID] = @intJobsID
AND		CP.[EmployerKey] = '2'
AND		CO.[OptOutFlag] = 0


/************************************************************
		DataOutEuroC06BeniSourceCOBRAFamilyMember
		Update Plan information for product 3
************************************************************/
UPDATE	DOFM
SET		
		[PLAN_3] =
			CASE
				WHEN CP.[EmployerKey] = '3' THEN CP.[EmployerKey]
				ELSE Null
			END,                                                       	-- [PLAN_3]
		[ELIG_3] = 
			CASE
				WHEN CP.[EmployerKey] = '3' THEN PC.[eeCoverageLevelsID]
				ELSE Null
			END,                                                       	-- [ELIG_3]
		[ProductBAFFCode3] = 
			CASE
				WHEN CP.[EmployerKey] = '3' THEN CP.[EmployerKey]
				ELSE Null
			END,                                                       		-- [ProductBAFFCode3]
		[OptionBAFFCode3] = 
			CASE
				WHEN CP.[EmployerKey] = '3' THEN CO.[EmployerKey]
				ELSE Null
			END,                                                       		-- [CoverageLevelBAFFCode1]
		[CoverageLevelBAFFCode3] = 
			CASE
				WHEN CP.[EmployerKey] = '3' THEN PC.[eeCoverageLevelsID]
				ELSE Null
			END                                                       		-- [OptionBAFFCode3]
FROM	DataOutEuroC06BeniSourceCOBRAFamilyMember AS DOFM
		INNER JOIN PersonCoverage50 		AS 	PC	ON 	PC.[PersonsID] 	= DOFM.[PersonsID]
		INNER JOIN camProducts 				AS 	CP 	ON 	CP.[ProductsID] = PC.[ProductsID]
		INNER JOIN camOptions 				AS 	CO	ON 	CO.[ProductsID] = PC.[ProductsID]
													AND CO.[OptionsID] 	= PC.[OptionsID]
		INNER JOIN Dependents50 			AS 	D 	ON  D.[MapperID] 	= DOFM.[DependentsMapperID]
		INNER JOIN DependentCoverage50 		AS 	DC 	ON 	DC.[DependentsID] = D.[DependentsID]
													AND DC.[PersonsCoverageID] = PC.[PersonsCoverageID]
WHERE	DOFM.[mapJobsID] = @intJobsID
AND		CP.[EmployerKey] = '3'
AND		CO.[OptOutFlag] = 0


/*************************************************************************
CONVERSION
*************************************************************************/
EXEC sp_Conversion 					@intEmployersID, @intJobsID, 'DataOutEuroC06BeniSourceCOBRAPQB'
EXEC sp_Conversion 					@intEmployersID, @intJobsID, 'DataOutEuroC06BeniSourceCOBRAPQBOnly'
EXEC sp_Conversion 					@intEmployersID, @intJobsID, 'DataOutEuroC06BeniSourceCOBRAFamilyMember'
EXEC sp_Conversion 					@intEmployersID, @intJobsID, 'DataOutEuroC06BeniSourceCOBRADOL'
EXEC sp_Conversion 					@intEmployersID, @intJobsID, 'DataOutEuroC06BeniSourceCOBRADOLFM'
EXEC sp_Conversion 					@intEmployersID, @intJobsID, 'DataOutEuroC06BeniSourceCOBRABenefitPlan'


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 9
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Update COCODE
************************************************************/
UPDATE	DOPQBO
SET		[COCODE] = DOPQB.[COCODE]
FROM	DataOutEuroC06BeniSourceCOBRAPQBOnly AS DOPQBO
		INNER JOIN DataOutEuroC06BeniSourceCOBRAPQB AS DOPQB
			ON 	DOPQB.[mapJobsID]	=	DOPQBO.[mapJobsID]
			AND	DOPQB.[MapperID]	=	DOPQBO.[MapperID]
WHERE	DOPQBO.[mapJobsID] = @intJobsID


/*************************************************************************
BUSINESS RULES
*************************************************************************/
-- MMDDCCYY
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutEuroC06BeniSourceCOBRAPQB', 			'DOB', 			999
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutEuroC06BeniSourceCOBRAPQB', 			'LOSS_OF_C', 	999
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutEuroC06BeniSourceCOBRAPQB', 			'EVENT_DATE', 	999
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutEuroC06BeniSourceCOBRAPQB', 			'NOTE_DATE', 	999
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutEuroC06BeniSourceCOBRAPQB', 			'HIRE_DATE', 	999
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutEuroC06BeniSourceCOBRAPQB', 			'FIELD68', 		999
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutEuroC06BeniSourceCOBRAPQB', 			'FIELD69', 		999
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutEuroC06BeniSourceCOBRAPQB', 			'FIELD70', 		999
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutEuroC06BeniSourceCOBRAPQB', 			'FIELD71', 		999
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutEuroC06BeniSourceCOBRAPQB', 			'FIELD72', 		999

EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutEuroC06BeniSourceCOBRAPQBOnly', 		'DOB', 			999
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutEuroC06BeniSourceCOBRAPQBOnly', 		'LOSS_OF_C', 	999
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutEuroC06BeniSourceCOBRAPQBOnly', 		'EVENT_DATE', 	999
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutEuroC06BeniSourceCOBRAPQBOnly', 		'NOTE_DATE', 	999
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutEuroC06BeniSourceCOBRAPQBOnly', 		'HIRE_DATE', 	999
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutEuroC06BeniSourceCOBRAPQBOnly', 		'FIELD68', 		999
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutEuroC06BeniSourceCOBRAPQBOnly', 		'FIELD69', 		999
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutEuroC06BeniSourceCOBRAPQBOnly', 		'FIELD70', 		999
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutEuroC06BeniSourceCOBRAPQBOnly', 		'FIELD71', 		999
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutEuroC06BeniSourceCOBRAPQBOnly', 		'FIELD72', 		999

EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutEuroC06BeniSourceCOBRAFamilyMember', 	'DOB', 			999

EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutEuroC06BeniSourceCOBRADOL', 			'DOB', 			999

EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutEuroC06BeniSourceCOBRADOLFM', 			'DOB', 			999


EXEC sp_br_ReplaceField				@intEmployersID, @intJobsID, 'DataOutEuroC06BeniSourceCOBRAPQB', 			'SSN',		'-', ''
EXEC sp_br_ReplaceField				@intEmployersID, @intJobsID, 'DataOutEuroC06BeniSourceCOBRAPQB', 			'FAM_SSN',	'-', ''

EXEC sp_br_ReplaceField				@intEmployersID, @intJobsID, 'DataOutEuroC06BeniSourceCOBRAPQBOnly', 		'SSN',		'-', ''
EXEC sp_br_ReplaceField				@intEmployersID, @intJobsID, 'DataOutEuroC06BeniSourceCOBRAPQBOnly', 		'FAM_SSN',	'-', ''

EXEC sp_br_ReplaceField				@intEmployersID, @intJobsID, 'DataOutEuroC06BeniSourceCOBRAFamilyMember', 	'SSN',		'-', ''
EXEC sp_br_ReplaceField				@intEmployersID, @intJobsID, 'DataOutEuroC06BeniSourceCOBRAFamilyMember', 	'FAM_SSN',	'-', ''

EXEC sp_br_ReplaceField				@intEmployersID, @intJobsID, 'DataOutEuroC06BeniSourceCOBRADOL', 			'SSN',		'-', ''

EXEC sp_br_ReplaceField				@intEmployersID, @intJobsID, 'DataOutEuroC06BeniSourceCOBRADOLFM', 			'SSN',		'-', ''
EXEC sp_br_ReplaceField				@intEmployersID, @intJobsID, 'DataOutEuroC06BeniSourceCOBRADOLFM', 			'FAM_SSN',	'-', ''

-- Don't need these anymore -- njohnson 7/30/2004
-- EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutEuroC06BeniSourceCOBRABenefitPlan', 	'FIELD68', 		999
-- EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutEuroC06BeniSourceCOBRABenefitPlan', 	'FIELD69', 		999
-- EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutEuroC06BeniSourceCOBRABenefitPlan', 	'FIELD70', 		999
-- EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutEuroC06BeniSourceCOBRABenefitPlan', 	'FIELD71', 		999
-- EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutEuroC06BeniSourceCOBRABenefitPlan', 	'FIELD72', 		999

EXEC sp_br_ReplaceField				@intEmployersID, @intJobsID, 'DataOutEuroC06BeniSourceCOBRABenefitPlan', 	'SSN',		'-', ''


EXEC 	sp_br_ZeroPad				@intEmployersID, @intJobsID


/************************************************************
		6.2.6.2.	On the Secondary Record Benefit Plan Assignment Record Type 3: 
					If the PQB is a single dependent (e.g. Overage Dependent or Ex-Spouse without 
					children), then the coverage code for Elig_1, Elig_2 and/or Elig_3 should be ‘A’.
************************************************************/
create table #PQBDep
	(
		PersonsID			int,
      	DependentsMapperID	uniqueidentifier,
      	Total				tinyint
	)

INSERT	INTO #PQBDep
		(
			PersonsID,
			DependentsMapperID,
			Total
		)
SELECT	DISTINCT 
		D.[PersonsID], 
		D.[MapperID], 
		(
			SELECT COUNT(*)
			FROM	DataOutEuroC06BeniSourceCOBRAPQB AS DOPQB
			WHERE	D.[PersonsID]	=	DOPQB.[PersonsID]
		)
FROM	DataOutEuroC06BeniSourceCOBRAPQB AS DOPQB
		INNER JOIN Dependents50 AS D
			ON	D.[mapJobsID]				=	DOPQB.[mapJobsID]
			AND	D.[PersonsID]				=	DOPQB.[PersonsID]
			AND	D.[MapperID]				=	DOPQB.[DependentsMapperID]
WHERE	DOPQB.[mapJobsID] = @intJobsID
AND		DOPQB.[IsSubscriber] = 0										-- 	Dependent
GROUP BY
		D.[PersonsID], 
		D.[MapperID]


-- Medical
UPDATE	DOBP
SET		[Elig_1] = 'A'
FROM	#PQBDep AS Child
		INNER JOIN DataOutEuroC06BeniSourceCOBRABenefitPlan AS DOBP
			ON 	DOBP.[DependentsMapperID]	=	Child.[DependentsMapperID]
		LEFT JOIN DataOutEuroC06BeniSourceCOBRAFamilyMember AS DOFM
			ON 	DOFM.[MapperID] 			= 	DOBP.[MapperID]
			AND	DOFM.[ProductBAFFCode1]		=	DOBP.[ProductBAFFCode1]
			AND DOFM.[PersonsID] 			IS 	NULL
WHERE	DOBP.[mapJobsID] = @intJobsID
AND		DOBP.[IsSubscriber] = 0
AND		DOBP.[ProductBAFFCode1] = '1'
AND		Child.[Total] = 1


-- Dental
UPDATE	DOBP
SET		[Elig_2] = 'A'
FROM	#PQBDep AS Child
		INNER JOIN DataOutEuroC06BeniSourceCOBRABenefitPlan AS DOBP
			ON 	DOBP.[DependentsMapperID]	=	Child.[DependentsMapperID]
		LEFT JOIN DataOutEuroC06BeniSourceCOBRAFamilyMember AS DOFM
			ON 	DOFM.[MapperID] 			= 	DOBP.[MapperID]
			AND	DOFM.[ProductBAFFCode2]		=	DOBP.[ProductBAFFCode2]
			AND DOFM.[PersonsID] 			IS 	NULL
WHERE	DOBP.[mapJobsID] = @intJobsID
AND		DOBP.[IsSubscriber] = 0
AND		DOBP.[ProductBAFFCode2] = '2'
AND		Child.[Total] = 1


-- Vision/Non Student
UPDATE	DOBP
SET		[Elig_3] = 'A'
FROM	#PQBDep AS Child
		INNER JOIN DataOutEuroC06BeniSourceCOBRABenefitPlan AS DOBP
			ON 	DOBP.[DependentsMapperID]	=	Child.[DependentsMapperID]
		LEFT JOIN DataOutEuroC06BeniSourceCOBRAFamilyMember AS DOFM
			ON 	DOFM.[MapperID] 			= 	DOBP.[MapperID]
			AND	DOFM.[ProductBAFFCode3]		=	DOBP.[ProductBAFFCode3]
			AND DOFM.[PersonsID] 			IS 	NULL
WHERE	DOBP.[mapJobsID] = @intJobsID
AND		DOBP.[IsSubscriber] = 0
AND		DOBP.[ProductBAFFCode3] = '3'
AND		Child.[Total] = 1


DROP TABLE #PQBDep


/*************************************************************************
		6.2.6.3.	On the Secondary Record Benefit Plan Assignment Record Type 3: 
					If the PQB is an Ex-Spouse who will be taking one child, then the coverage code 
					for Elig_1, Elig_2 and/or Elig_3 should be ‘B’. 
					If the Ex-Spouse is taking more than 1 child, then the coverage code for Elig_1, 
					Elig_2 and/or Elig_3 should be ‘C’.
*************************************************************************/
create table #PQBSpouse
	(
		PersonsID				int,
      	DependentsMapperID		uniqueidentifier,
      	eeDependentRelationID	int,
      	Total					tinyint
    )

-- Counting both child and spouse
INSERT	INTO #PQBSpouse
		(
			PersonsID,		
			DependentsMapperID,
			eeDependentRelationID,
			Total
		)
SELECT	DISTINCT 
		D.[PersonsID],
		D.[MapperID], 
		D.[eeDependentRelationID],
		(
			SELECT COUNT(*)
			FROM	DataOutEuroC06BeniSourceCOBRAPQB AS DOPQB
			WHERE	D.[PersonsID]	=	DOPQB.[PersonsID]
		)
FROM	DataOutEuroC06BeniSourceCOBRAPQB AS DOPQB
		INNER JOIN Dependents50 AS D
			ON	D.[mapJobsID]				=	DOPQB.[mapJobsID]
			AND	D.[PersonsID]				=	DOPQB.[PersonsID]
			AND	D.[MapperID]				=	DOPQB.[DependentsMapperID]
WHERE	DOPQB.[mapJobsID] = @intJobsID
AND		DOPQB.[IsSubscriber] = 0										-- 	Dependent
AND		DOPQB.[eeEventsID] = 11											--	Divorce
GROUP BY
		D.[PersonsID],
		D.[MapperID],
		D.[eeDependentRelationID]


-- Medical
UPDATE	DOBP
SET		[Elig_1] = 
			CASE 
				WHEN Spouse.[Total] = 1 THEN DOBP.[Elig_1]
				WHEN Spouse.[Total] = 2 THEN 'B'
				WHEN Spouse.[Total] > 2 THEN 'C'
				ELSE NULL
			END
FROM	#PQBSpouse AS Spouse
		INNER JOIN DataOutEuroC06BeniSourceCOBRABenefitPlan AS DOBP
			ON 	DOBP.[DependentsMapperID]	=	Spouse.[DependentsMapperID]
WHERE	DOBP.[mapJobsID] = @intJobsID
AND		DOBP.[IsSubscriber] = 0
AND		DOBP.[ProductBAFFCode1] = '1'


-- Dental
UPDATE	DOBP
SET		[Elig_2] = 
			CASE 
				WHEN Spouse.[Total] = 1 THEN DOBP.[Elig_2]
				WHEN Spouse.[Total] = 2 THEN 'B'
				WHEN Spouse.[Total] > 2 THEN 'C'
				ELSE NULL
			END
FROM	#PQBSpouse AS Spouse
		INNER JOIN DataOutEuroC06BeniSourceCOBRABenefitPlan AS DOBP
			ON 	DOBP.[DependentsMapperID]	=	Spouse.[DependentsMapperID]
WHERE	DOBP.[mapJobsID] = @intJobsID
AND		DOBP.[IsSubscriber] = 0
AND		DOBP.[ProductBAFFCode2] = '2'


-- Vision
UPDATE	DOBP
SET		[Elig_3] = 
			CASE 
				WHEN Spouse.[Total] = 1 THEN DOBP.[Elig_3]
				WHEN Spouse.[Total] = 2 THEN 'B'
				WHEN Spouse.[Total] > 2 THEN 'C'
				ELSE NULL
			END
FROM	#PQBSpouse AS Spouse
		INNER JOIN DataOutEuroC06BeniSourceCOBRABenefitPlan AS DOBP
			ON 	DOBP.[DependentsMapperID]	=	Spouse.[DependentsMapperID]
WHERE	DOBP.[mapJobsID] = @intJobsID
AND		DOBP.[IsSubscriber] = 0
AND		DOBP.[ProductBAFFCode3] = '3'


/************************************************************
		Insert the DEPENDENT Data into  -- DataOutEuroC06BeniSourceCOBRAFamilyMember
************************************************************/
INSERT	INTO DataOutEuroC06BeniSourceCOBRAFamilyMember(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		--[RecordID],
		[PersonsID],
		[SubscriberMapperID],
		[IsSubscriber],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[SSN],
		-- [CONTROL],
		[LAST],
		[FIRST],
		[MID],
		-- [COCODE],
		-- [CO_BRCD],
		[SEX],
		-- [TITLE],
		[RELATION],
		[FAM_SSN],
		[DOB],
		-- [FIELD13],
		-- [FIELD14],
		-- [FIELD15],
		-- [FIELD16],
		-- [FIELD17],
		-- [FIELD18],
		-- [FIELD19],
		-- [FIELD20],
		-- [FIELD21],
		[PLAN_1],
		[ELIG_1],
		[PLAN_2],
		[ELIG_2],
		[PLAN_3],
		[ELIG_3],
		-- [PLAN_4],
		-- [ELIG_4],
		-- [PLAN_5],
		-- [ELIG_5],
		-- [PLAN_6],
		-- [ELIG_6],
		-- [PLAN_7],
		-- [ELIG_7],
		-- [PLAN_8],
		-- [ELIG_8],
		-- [PLAN_9],
		-- [ELIG_9],
		-- [FIELD40],
		-- [FIELD41],
		-- [FIELD42],
		-- [FIELD43],
		-- [FIELD44],
		-- [FIELD45],
		-- [FIELD46],
		-- [FIELD47],
		-- [FIELD48],
		-- [FIELD49],
		-- [FIELD50],
		-- [FIELD51],
		-- [FIELD52],
		-- [FIELD53],
		-- [FIELD54],
		-- [FIELD55],
		-- [FIELD56],
		-- [FIELD57],
		-- [FIELD58],
		-- [FIELD59],
		-- [FIELD60],
		-- [FIELD61],
		-- [FIELD62],
		-- [FIELD63],
		-- [FIELD64],
		-- [FIELD65],
		-- [FIELD66],
		-- [FIELD67],
		-- [FIELD68],
		-- [FIELD69],
		-- [FIELD70],
		-- [FIELD71],
		-- [FIELD72],
		-- [FIELD73],
		-- [FIELD74],
		-- [FIELD75],
		-- [FIELD76],
		-- [FIELD77],
		-- [FIELD78],
		-- [FIELD79],
		-- [FIELD80],
		-- [FIELD81],
		-- [FIELD82],
		-- [FIELD83],
		-- [FIELD84],
		-- [FIELD85],
		-- [FIELD86],
		-- [FIELD87],
		-- [FIELD88],
		-- [FIELD89],
		-- [FIELD90],
		-- [FIELD91],
		-- [FIELD92],
		-- [FIELD93],
		-- [FIELD94],
		-- [FIELD95],
		-- [FIELD96],
		-- [FIELD97],
		-- [FIELD98],
		-- [FIELD99],
		-- [FIELD100],
		-- [FIELD101],
		-- [FIELD102],
		-- [FIELD103],
		-- [FIELD104],
		-- [ProductBAFFCode],
		-- [OptionBAFFCode],
		-- [CoverageLevelBAFFCode],
		-- [AdditionalInformation],
		[ProductBAFFCode1],
		[ProductBAFFCode2],
		[ProductBAFFCode3],
		[OptionBAFFCode1],
		[OptionBAFFCode2],
		[OptionBAFFCode3],
		[CoverageLevelBAFFCode1],
		[CoverageLevelBAFFCode2],
		[CoverageLevelBAFFCode3],
		-- [CampusProductsID],
		-- [CampusOptionsID],
		-- [CampuseeCoverageLevelsID],
		-- [ProcessOrder],
		[IncludeInFile],
		[ArchiveData],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT DISTINCT
				DOPQB.[mapEmployersID],                                        -- [mapEmployersID]
				DOPQB.[mapJobsID],                                              -- [mapJobsID]
				DOPQB.[mapFileLoadLogID],                                             	-- [mapFileLoadLogID]
				--RecordID,                                                     -- [RecordID]
				DOPQB.[PersonsID],                                                  -- [PersonsID]
				DOPQB.[SubscriberMapperID],                                         			-- [SubscriberMapperID]
				DOPQB.[IsSubscriber],                                                 				-- [IsSubscriber]
				DOPQB.[PersonsMapperID],                                            		-- [PersonsMapperID]
				DOPQB.[DependentsMapperID],                                         			-- [DependentsMapperID]
				DOPQB.[MapperID],                                                   -- [MapperID]
				DOPQB.[SSN],                                                        -- [SSN]
				-- P.[CONTROL],                                                 -- [CONTROL]
				DOPQB.[LAST],                                                   -- [LAST]
				DOPQB.[FIRST],                                                  -- [FIRST]
				DOPQB.[MID],                                                 -- [MID]
				-- P.[COCODE],                                                  -- [COCODE]
				-- P.[CO_BRCD],                                                 -- [CO_BRCD]
				DOPQB.[SEX],                                                 -- [SEX]
				-- P.[TITLE],                                                   -- [TITLE]
				DOPQB.[RELATION],                                      -- [RELATION]
				DOPQB.[FAM_SSN],                                                      	-- [FAM_SSN]
				DOPQB.[DOB],                                                -- [DOB]
				-- P.[FIELD13],                                                 -- [FIELD13]
				-- P.[FIELD14],                                                 -- [FIELD14]
				-- P.[FIELD15],                                                 -- [FIELD15]
				-- P.[FIELD16],                                                 -- [FIELD16]
				-- P.[FIELD17],                                                 -- [FIELD17]
				-- P.[FIELD18],                                                 -- [FIELD18]
				-- P.[FIELD19],                                                 -- [FIELD19]
				-- P.[FIELD20],                                                 -- [FIELD20]
				-- P.[FIELD21],                                                 -- [FIELD21]
				DOPQB.[PLAN_1],                                                	-- [PLAN_1]
				DOPQB.[ELIG_1],                                                 -- [ELIG_1]
				DOPQB.[PLAN_2],                                                	-- [PLAN_2]
				DOPQB.[ELIG_2],													-- [ELIG_2]
				DOPQB.[PLAN_3],                                               	-- [PLAN_3]
				DOPQB.[ELIG_3],                                                	-- [ELIG_3]
				-- P.[PLAN_4],                                                 	-- [PLAN_4]
				-- P.[ELIG_4],                                                 	-- [ELIG_4]
				-- P.[PLAN_5],                                                 	-- [PLAN_5]
				-- P.[ELIG_5],                                         	-- [ELIG_5]
				-- P.[PLAN_6],                                                 	-- [PLAN_6]
				-- P.[ELIG_6],                                                 	-- [ELIG_6]
				-- P.[PLAN_7],                                                  -- [PLAN_7]
				-- P.[ELIG_7],                                                  -- [ELIG_7]
				-- P.[PLAN_8],                                                  -- [PLAN_8]
				-- P.[ELIG_8],                                                  -- [ELIG_8]
				-- P.[PLAN_9],                                                  -- [PLAN_9]
				-- P.[ELIG_9],                                                  -- [ELIG_9]
				-- P.[FIELD40],                                                 -- [FIELD40]
				-- P.[FIELD41],                                                 -- [FIELD41]
				-- P.[FIELD42],                                                 -- [FIELD42]
				-- P.[FIELD43],                                                 -- [FIELD43]
				-- P.[FIELD44],                                                 -- [FIELD44]
				-- P.[FIELD45],                                                 -- [FIELD45]
				-- P.[FIELD46],                                                 -- [FIELD46]
				-- P.[FIELD47],                                                 -- [FIELD47]
				-- P.[FIELD48],                                                 -- [FIELD48]
				-- P.[FIELD49],                                                 -- [FIELD49]
				-- P.[FIELD50],                                                 -- [FIELD50]
				-- P.[FIELD51],                                                 -- [FIELD51]
				-- P.[FIELD52],                                                 -- [FIELD52]
				-- P.[FIELD53],                                                 -- [FIELD53]
				-- P.[FIELD54],                                                 -- [FIELD54]
				-- P.[FIELD55],                                                 -- [FIELD55]
				-- P.[FIELD56],                                                 -- [FIELD56]
				-- P.[FIELD57],                                                 -- [FIELD57]
				-- P.[FIELD58],                                                 -- [FIELD58]
				-- P.[FIELD59],                                                 -- [FIELD59]
				-- P.[FIELD60],                                                 -- [FIELD60]
				-- P.[FIELD61],                                                 -- [FIELD61]
				-- P.[FIELD62],                                                 -- [FIELD62]
				-- P.[FIELD63],                                                 -- [FIELD63]
				-- P.[FIELD64],                                                 -- [FIELD64]
				-- P.[FIELD65],                                                 -- [FIELD65]
				-- P.[FIELD66],                                                 -- [FIELD66]
				-- P.[FIELD67],                                                 -- [FIELD67]
				-- P.[FIELD68],                                                 -- [FIELD68]
				-- P.[FIELD69],                                                 -- [FIELD69]
				-- P.[FIELD70],                                                 -- [FIELD70]
				-- P.[FIELD71],                                                 -- [FIELD71]
				-- P.[FIELD72],                                                 -- [FIELD72]
				-- P.[FIELD73],                                                 -- [FIELD73]
				-- P.[FIELD74],                                                 -- [FIELD74]
				-- P.[FIELD75],                                                 -- [FIELD75]
				-- P.[FIELD76],                                                 -- [FIELD76]
				-- P.[FIELD77],                                                 -- [FIELD77]
				-- P.[FIELD78],                                                 -- [FIELD78]
				-- P.[FIELD79],                                                 -- [FIELD79]
				-- P.[FIELD80],                                                 -- [FIELD80]
				-- P.[FIELD81],                                                 -- [FIELD81]
				-- P.[FIELD82],                                                 -- [FIELD82]
				-- P.[FIELD83],                                                 -- [FIELD83]
				-- P.[FIELD84],                                                 -- [FIELD84]
				-- P.[FIELD85],                                                 -- [FIELD85]
				-- P.[FIELD86],                                                 -- [FIELD86]
				-- P.[FIELD87],                                                 -- [FIELD87]
				-- P.[FIELD88],                                                 -- [FIELD88]
				-- P.[FIELD89],                                                 -- [FIELD89]
				-- P.[FIELD90],                                                 -- [FIELD90]
				-- P.[FIELD91],                                                 -- [FIELD91]
				-- P.[FIELD92],                                                 -- [FIELD92]
				-- P.[FIELD93],                                                 -- [FIELD93]
				-- P.[FIELD94],                                                 -- [FIELD94]
				-- P.[FIELD95],                                                 -- [FIELD95]
				-- P.[FIELD96],                                                 -- [FIELD96]
				-- P.[FIELD97],                                                 -- [FIELD97]
				-- P.[FIELD98],                                                 -- [FIELD98]
				-- P.[FIELD99],                                                 -- [FIELD99]
				-- P.[FIELD100],                                                -- [FIELD100]
				-- P.[FIELD101],                                                -- [FIELD101]
				-- P.[FIELD102],                                                -- [FIELD102]
				-- P.[FIELD103],                                                -- [FIELD103]
				-- P.[FIELD104],                                                -- [FIELD104]
				-- P.[ProductBAFFCode],                                            -- [ProductBAFFCode]
				-- P.[OptionBAFFCode],                                               -- [OptionBAFFCode]
				-- P.[CoverageLevelBAFFCode],                                        -- [CoverageLevelBAFFCode]
				-- P.[AdditionalInformation],                                        -- [AdditionalInformation]
				DOPQB.[ProductBAFFCode1],                                  		-- [ProductBAFFCode1]
				DOPQB.[ProductBAFFCode2],                                       -- [ProductBAFFCode2]
				DOPQB.[ProductBAFFCode3],										-- [ProductBAFFCode3]
				DOPQB.[OptionBAFFCode1],                                                       		-- [OptionBAFFCode1]
				DOPQB.[OptionBAFFCode2],                                                       		-- [OptionBAFFCode2]
				DOPQB.[OptionBAFFCode3],                                                       		-- [CoverageLevelBAFFCode1]
				DOPQB.[CoverageLevelBAFFCode1],                                                       		-- [CoverageLevelBAFFCode2]
				DOPQB.[CoverageLevelBAFFCode2],                                                       		-- [CoverageLevelBAFFCode3]
				DOPQB.[CoverageLevelBAFFCode3],                                                       		-- [OptionBAFFCode3]
				-- P.[CampusProductsID],                                             -- [CampusProductsID]
				-- P.[CampusOptionsID],                                              -- [CampusOptionsID]
				-- P.[CampuseeCoverageLevelsID],                                     -- [CampuseeCoverageLevelsID]
				-- P.[ProcessOrder],                                                 -- [ProcessOrder]
				1,                                                				-- [IncludeInFile]
				1,                                                  			-- [ArchiveData]
				NULL,                                                           -- [ErrorFlag]
				NULL                                              -- [ActionFlag]

		FROM 	DataOutEuroC06BeniSourceCOBRAPQB AS DOPQB
				INNER JOIN #PQBSpouse AS Spouse	ON	Spouse.[DependentsMapperID] 	= 	DOPQB.[DependentsMapperID]
												AND	Spouse.[eeDependentRelationID]	!=	2	-- Non Spouse
		WHERE	DOPQB.[mapJobsID] = @intJobsID
		)


-- Medical
UPDATE	DOFM
SET		[Elig_1] = 
			CASE 
				WHEN Spouse.[Total] = 1 THEN DOFM.[Elig_1]
				WHEN Spouse.[Total] = 2 THEN 'B'
				WHEN Spouse.[Total] > 2 THEN 'C'
				ELSE NULL
			END
FROM	#PQBSpouse AS Spouse
		INNER JOIN DataOutEuroC06BeniSourceCOBRAFamilyMember AS DOFM
			ON 	DOFM.[DependentsMapperID]	=	Spouse.[DependentsMapperID]
WHERE	DOFM.[mapJobsID] = @intJobsID
AND		DOFM.[IsSubscriber] = 0
AND		DOFM.[ProductBAFFCode1] = '1'


-- Dental
UPDATE	DOFM
SET		[Elig_2] = 
			CASE 
				WHEN Spouse.[Total] = 1 THEN DOFM.[Elig_2]
				WHEN Spouse.[Total] = 2 THEN 'B'
				WHEN Spouse.[Total] > 2 THEN 'C'
				ELSE NULL
			END
FROM	#PQBSpouse AS Spouse
		INNER JOIN DataOutEuroC06BeniSourceCOBRAFamilyMember AS DOFM
			ON 	DOFM.[DependentsMapperID]	=	Spouse.[DependentsMapperID]
WHERE	DOFM.[mapJobsID] = @intJobsID
AND		DOFM.[IsSubscriber] = 0
AND		DOFM.[ProductBAFFCode2] = '2'


-- Vision
UPDATE	DOFM
SET		[Elig_3] = 
			CASE 
				WHEN Spouse.[Total] = 1 THEN DOFM.[Elig_3]
				WHEN Spouse.[Total] = 2 THEN 'B'
				WHEN Spouse.[Total] > 2 THEN 'C'
				ELSE NULL
			END
FROM	#PQBSpouse AS Spouse
		INNER JOIN DataOutEuroC06BeniSourceCOBRAFamilyMember AS DOFM
			ON 	DOFM.[DependentsMapperID]	=	Spouse.[DependentsMapperID]
WHERE	DOFM.[mapJobsID] = @intJobsID
AND		DOFM.[IsSubscriber] = 0
AND		DOFM.[ProductBAFFCode3] = '3'


-- Err non spouse record from DataOutEuroC06BeniSourceCOBRAPQBOnly table
UPDATE	DOPQB
SET		[ErrorFlag] = 4
FROM	#PQBSpouse AS Spouse
		INNER JOIN DataOutEuroC06BeniSourceCOBRAPQBOnly AS DOPQB
			ON 	DOPQB.[DependentsMapperID]		=	Spouse.[DependentsMapperID]
			AND	Spouse.[eeDependentRelationID] 	!=	2
WHERE	DOPQB.[mapJobsID] = @intJobsID
AND		DOPQB.[ErrorFlag] IS NULL


DROP TABLE #PQBSpouse


-- 	Err DataOutEuroC06BeniSourceCOBRABenefitPlan record that
-- 	was err from above "non spouse record from DataOutEuroC06BeniSourceCOBRAPQBOnly table"
UPDATE	DOBP
SET		[ErrorFlag] = 4
FROM	DataOutEuroC06BeniSourceCOBRABenefitPlan AS DOBP
		INNER JOIN DataOutEuroC06BeniSourceCOBRAPQBOnly AS DOPQB	ON 	DOPQB.[mapJobsID]	=	DOBP.[mapJobsID]
																	AND DOPQB.[MapperID]	=	DOBP.[MapperID]
																	AND	DOPQB.[ErrorFlag] 	=	4
WHERE	DOBP.[mapJobsID] = @intJobsID
AND		DOBP.[ErrorFlag] IS NULL


/***********************************************************
UPDATE THE TERMINATION RECORDS
***********************************************************/
EXEC sp_Change_Mark_New_Records		@mapEmployersId 	= @intEmployersID, 
									@mapJobsId 			= @intJobsID,
									@vcAdditionalClause = '',
									@intAddBackTerm		= 0,
									@intAddBackChange	= 0


/***********************************************************
		Delete People that we have already sent
***********************************************************/
UPDATE 	DOO
SET 	[ErrorFlag] = 2
FROM 	DataOutEuroC06BeniSourceCOBRAPQBOnly AS DOO
		INNER JOIN DataOutEuroC06BeniSourceCOBRAPQB AS DO 
			ON 	DO.[mapJobsID]	=	DOO.[mapJobsID]
			AND	DO.[MapperID] 	= 	DOO.[MapperID]
		INNER JOIN ArchiveDataOutEuroC06BeniSourceCOBRAPQB AS ADO 
			ON 	ADO.[mapJobsID]	=	DO.[mapJobsID]
			AND	ADO.[MapperID] 	= 	DO.[MapperID]
			AND ISNULL(ADO.[EVENT_DATE], '') 		= 	ISNULL(DO.[EVENT_DATE], '')
			AND	ISNULL(ADO.[ProductBAFFCode1], '') 	= 	ISNULL(DO.[ProductBAFFCode1], '')
			AND	ISNULL(ADO.[ProductBAFFCode2], '') 	= 	ISNULL(DO.[ProductBAFFCode2], '')
			AND	ISNULL(ADO.[ProductBAFFCode3], '') 	= 	ISNULL(DO.[ProductBAFFCode3], '')
			AND	ISNULL(ADO.[ProductBAFFCode19], '') = 	ISNULL(DO.[ProductBAFFCode19], '')
WHERE 	DOO.[mapJobsID] = @intJobsID
AND		(
			DOO.[ErrorFlag] IS NULL OR
			DOO.[ErrorFlag] = 0
		)



IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END


/***********************************************************
		Stamp all record in the PQB table with RELATION = PQB
***********************************************************/
UPDATE	DOPQB
SET		[RELATION] = 'PQB'
FROM	DataOutEuroC06BeniSourceCOBRAPQBOnly AS DOPQB
WHERE	[mapJobsID] = @intJobsID
AND		[RELATION] != 'PQB'
AND		[ErrorFlag] IS NULL


/***********************************************************
		Stamp all record in the PQB table with FAM_SSN = NULL
***********************************************************/
UPDATE	DOPQB
SET		[FAM_SSN] = NULL
FROM	DataOutEuroC06BeniSourceCOBRAPQBOnly AS DOPQB
WHERE	[mapJobsID] = @intJobsID
AND		[FAM_SSN] IS NOT NULL
AND		[ErrorFlag] IS NULL


/***********************************************************
		DataOutEuroC06BeniSourceCOBRAFamilyMember
		Field 1 on the record should be populated with the PQB's SSN
***********************************************************/
UPDATE	DOFM
SET		[SSN] = DOPQB.[SSN]
FROM	DataOutEuroC06BeniSourceCOBRAFamilyMember AS DOFM
		INNER JOIN DataOutEuroC06BeniSourceCOBRAPQBOnly AS DOPQB
			ON	DOPQB.[mapJobsID]	=	DOFM.[mapJobsID]
			AND	DOPQB.[PersonsID]	=	DOFM.[PersonsID]
			AND	ISNULL(DOPQB.[SSN], '')	!=	ISNULL(DOFM.[SSN], '')
			AND	DOPQB.[ErrorFlag]	IS 	NULL
WHERE	DOFM.[mapJobsID] = @intJobsID
AND		DOFM.[ErrorFlag] IS NULL


/***********************************************************
		DataOutEuroC06BeniSourceCOBRABenefitPlan
		Field 1 on the record should be populated with the PQB's SSN
***********************************************************/
UPDATE	DOBP
SET		[SSN] = DOPQB.[SSN]
FROM	DataOutEuroC06BeniSourceCOBRABenefitPlan AS DOBP
		INNER JOIN DataOutEuroC06BeniSourceCOBRAPQBOnly AS DOPQB
			ON	DOPQB.[mapJobsID]	=	DOBP.[mapJobsID]
			AND	DOPQB.[PersonsID]	=	DOBP.[PersonsID]
			AND	ISNULL(DOPQB.[SSN], '')	!=	ISNULL(DOBP.[SSN], '')
			AND	DOPQB.[ErrorFlag]	IS 	NULL
WHERE	DOBP.[mapJobsID] = @intJobsID
AND		DOBP.[ErrorFlag] IS NULL


--UPDATE THE CAMPUS with People that have been sent to COBRA
--Do Not Update the Campus if We are in TEST MODE
IF @intTestMode = 0
	BEGIN
		DECLARE CobraUpdate CURSOR FAST_FORWARD FOR

		SELECT 	TableRecordIDMedical, TableRecordIDDental, TableRecordIDVision, TableRecordIDFSA, TableRecordIDEAP
		FROM 	DataOutEuroC06BeniSourceCOBRAPQB 
		WHERE 	(ErrorFlag IS NULL OR ErrorFlag <=0)

		OPEN CobraUpdate

		FETCH NEXT FROM CobraUpdate INTO @intTableRecordIDMed, @intTableRecordIDDent, @intTableRecordIDVis, @intTableRecordIDFSA, @intTableRecordIDEAP

		WHILE @@FETCH_STATUS = 0
			BEGIN
				--Check to see if there is a Medical Record
				IF @intTableRecordIDMed IS NOT NULL
					BEGIN
						SET @varSQL = 
							'
							UPDATE	[PersonDependentCobraCoverage] 
							SET 	SendStatusFlag = 1, 
									SendToCobraDate = ''' + CAST(GetDate() as varchar) + ''',
									AuditLogonID = -99 
							WHERE 	TableRecordID = ' + CAST(@intTableRecordIDMed as varchar)

						INSERT INTO mapExecuteStatements (mapEmployersID, mapJobsID, mapServerAddressesID, SQL, Completed) 
						Values (@intEmployersID, @intJobsID, @intLSServerAddressesID, @varSQL, 0)
					END

				--Check to see if there is a Dental Record
				IF @intTableRecordIDDent IS NOT NULL
					BEGIN
						SET @varSQL = 	
							'
							UPDATE 	[PersonDependentCobraCoverage] 
							SET 	SendStatusFlag = 1, 
									SendToCobraDate = ''' + CAST(GetDate() as varchar) + ''',
									AuditLogonID = -99
							WHERE 	TableRecordID = ' + CAST(@intTableRecordIDDent as varchar)

						INSERT INTO mapExecuteStatements (mapEmployersID, mapJobsID, mapServerAddressesID, SQL, Completed) 
						Values (@intEmployersID, @intJobsID, @intLSServerAddressesID, @varSQL, 0)
					END

				--Check to see if there is a Vision Record
				IF @intTableRecordIDVis IS NOT NULL
					BEGIN
						SET @varSQL = 	
							'
							UPDATE 	[PersonDependentCobraCoverage] 
							SET 	SendStatusFlag = 1, 
									SendToCobraDate = ''' + CAST(GetDate() as varchar) + ''',
									AuditLogonID = -99 
							WHERE 	TableRecordID = ' + CAST(@intTableRecordIDVis as varchar)

						INSERT INTO mapExecuteStatements (mapEmployersID, mapJobsID, mapServerAddressesID, SQL, Completed) 
						Values (@intEmployersID, @intJobsID, @intLSServerAddressesID, @varSQL, 0)
					END

				--Check to see if there is a FSA Record
				IF @intTableRecordIDFSA IS NOT NULL
					BEGIN
						SET @varSQL = 	
							'
							UPDATE 	[PersonDependentCobraCoverage] 
							SET 	SendStatusFlag = 1, 
									SendToCobraDate = ''' + CAST(GetDate() as varchar) + ''',
									AuditLogonID = -99 
							WHERE 	TableRecordID = ' + CAST(@intTableRecordIDFSA as varchar)

						INSERT INTO mapExecuteStatements (mapEmployersID, mapJobsID, mapServerAddressesID, SQL, Completed) 
						Values (@intEmployersID, @intJobsID, @intLSServerAddressesID, @varSQL, 0)
					END

				--Check to see if there is a EAP Record
				IF @intTableRecordIDEAP IS NOT NULL
					BEGIN
						SET @varSQL = 	
							'
							UPDATE 	[PersonDependentCobraCoverage] 
							SET 	SendStatusFlag = 1, 
									SendToCobraDate = ''' + CAST(GetDate() as varchar) + ''',
									AuditLogonID = -99 
							WHERE 	TableRecordID = ' + CAST(@intTableRecordIDEAP as varchar)

						INSERT INTO mapExecuteStatements (mapEmployersID, mapJobsID, mapServerAddressesID, SQL, Completed) 
						Values (@intEmployersID, @intJobsID, @intLSServerAddressesID, @varSQL, 0)
					END

				FETCH NEXT FROM CobraUpdate INTO @intTableRecordIDMed, @intTableRecordIDDent, @intTableRecordIDVis, @intTableRecordIDFSA, @intTableRecordIDEAP
			END

		CLOSE CobraUpdate

		DEALLOCATE CobraUpdate

		SET @varSQL = 	
			'
			UPDATE PDCC 
			SET 	SendStatusFlag = 2, 
					AuditLogonID = -99 
			FROM 	[PersonDependentCobraCoverage] AS PDCC 
					INNER JOIN [Options] AS O 
						ON 	PDCC.ProductsID = O.ProductsID 
						AND PDCC.OptionsID = O.OptionsID 
			WHERE 	PDCC.SendStatusFlag = 0 
			AND 	PDCC.RecordStatusFlag = 0 
			AND 	O.OptOutFlag = 1
			'

		INSERT INTO mapExecuteStatements (mapEmployersID, mapJobsID, mapServerAddressesID, SQL, Completed) 
		VALUES (@intEmployersID, @intJobsID, @intLSServerAddressesID, @varSQL, 0)
	END


/**********************************************************************************************	
**********************************************************************************************	
**********************************************************************************************	
--		Log the Changes if we are not running in Test Mode
**********************************************************************************************	
**********************************************************************************************	
**********************************************************************************************/
EXEC [dbo].[sp_br_ArchiveDataOut]	@intEmployersID, 
									@intJobsID,
									@intTestMode,
									1,
									1


/*************************************************************************
EDIT CHECKS
*************************************************************************/
EXEC	sp_br_JobApplyFunctionToFields_For_Job			@intJobsID, 'UPPER'

EXEC	sp_br_Denote_Null_Fields_With_Double_Quotes		@intJobsID, '""'


/*************************************************************************
HEADER / TRAILER
*************************************************************************/
/**********************
*****	Header  *******
**********************/


/**********************
*****	Trailer  ******
**********************/


/*************************************************************************
	File Name
*************************************************************************/
/*
UPDATE 	mapFileCreator
SET 	FileName = CONVERT(varchar, GETDATE(), 112)
WHERE 	mapJobsID = @intJobsID
*/


/*************************************************************************
	UPDATE LOAD LOG ID
*************************************************************************/
UPDATE 	mapFileLoadLog 
SET 	CompletedDateTime = GetDate(), LoadSuccess = 1
WHERE 	mapFileLoadLogID = @intLogLoadID	


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem Truncating the BAFF Tables'
			WHEN 2 THEN 'Error getting mapJob Pref Information'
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
