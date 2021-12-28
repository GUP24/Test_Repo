

CREATE PROCEDURE [eeMapper].[sp_Restore_Euro_C06_BeniSource_COBRA1](@intJobsID 		as int)
AS

/******************************************************************
Purpose :   This Proc will process most of the information for Euro BeniSource COBRA pull

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Thuy Bui		09/01/2004

History:	Thuy Bui 		09/01/2004		Created
*******************************************************************/



--Purge the data for the load
DELETE	tn
FROM	DataOutEuroC06BeniSourceCOBRAPQB AS tn
WHERE	[mapJobsID] = @intJobsID


/************************************************************
--Insert the PERSON Data into  -- DataOutEuroC06BeniSourceCOBRAPQB --
************************************************************/
INSERT	INTO DataOutEuroC06BeniSourceCOBRAPQB(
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
		[LocationID],
		[OrgField2ID],
		[eeEventsID],
		[SSN],
		[CONTROL],
		[LAST],
		[FIRST],
		[MID],
		[COCODE],
		[CO_BRCD],
		[SEX],
		[TITLE],
		[RELATION],
		[FAM_SSN],
		[DOB],
		[LOSS_OF_C],
		[EVENT_DATE],
		[QUAL_EVENT],
		[ADDRESS],
		[CITY],
		[STATE],
		[ZIP],
		[FIELD20],
		[FIELD21],
		[FIELD22],
		[FIELD23],
		[FIELD24],
		[FIELD25],
		[FIELD26],
		[FIELD27],
		[FIELD28],
		[FIELD29],
		[FIELD30],
		[FIELD31],
		[FIELD32],
		[FIELD33],
		[FIELD34],
		[FIELD35],
		[FIELD36],
		[FIELD37],
		[FIELD38],
		[FIELD39],
		[NOTE_DATE],
		[QUAL_ADD2],
		[FIELD42],
		[FIELD43],
		[FIELD44],
		[FIELD45],
		[FIELD46],
		[FIELD47],
		[FIELD48],
		[FIELD49],
		[FIELD50],
		[FIELD51],
		[FIELD52],
		[FIELD53],
		[FIELD54],
		[FIELD55],
		[FIELD56],
		[FIELD57],
		[FIELD58],
		[HIRE_DATE],
		[FIELD60],
		[FIELD61],
		[FIELD62],
		[FIELD63],
		[FIELD64],
		[FIELD65],
		[FIELD66],
		[FIELD67],
		[FIELD68],
		[FIELD69],
		[FIELD70],
		[FIELD71],
		[FIELD72],
		[FIELD73],
		[FIELD74],
		[FIELD75],
		[FIELD76],
		[FIELD77],
		[FIELD78],
		[FIELD79],
		[FIELD80],
		[FIELD81],
		[FIELD82],
		[FIELD83],
		[FIELD84],
		[FIELD85],
		[FIELD86],
		[FIELD87],
		[FIELD88],
		[FIELD89],
		[FIELD90],
		[FIELD91],
		[FIELD92],
		[FIELD93],
		[FIELD94],
		[FIELD95],
		[FIELD96],
		[FIELD97],
		[FIELD98],
		[FIELD99],
		[FIELD100],
		[FIELD101],
		[FIELD102],
		[FIELD103],
		[FIELD104],
		[ProductBAFFCode],
		[OptionBAFFCode],
		[CoverageLevelBAFFCode],
		[AdditionalInformation],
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
		[PLAN_6],
		[ELIG_6],
		[PLAN_7],
		[ELIG_7],
		[PLAN_8],
		[ELIG_8],
		[PLAN_9],
		[ELIG_9],
		[FLEX],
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
		[TableRecordIDMedical],
		[TableRecordIDDental],
		[TableRecordIDVision],
		[TableRecordIDFSA],
		[ProductBAFFCode29],
		[OptionBAFFCode29],
		[CoverageLevelBAFFCode29],
		[TableRecordIDEAP],
		[CampusProductsID],
		[CampusOptionsID],
		[CampuseeCoverageLevelsID],
		[ProcessOrder],
		[IncludeInFile],
		[ArchiveData],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT DISTINCT
				P.[mapEmployersID],                                               -- [mapEmployersID]
				P.[mapJobsID],                                                    -- [mapJobsID]
				P.[mapFileLoadLogID],                                             -- [mapFileLoadLogID]
				--RecordID,                                                     -- [RecordID]
				P.[PersonsID],                                                    -- [PersonsID]
				P.[SubscriberMapperID],                                           -- [SubscriberMapperID]
				P.[IsSubscriber],                                                 -- [IsSubscriber]
				P.[PersonsMapperID],                                              -- [PersonsMapperID]
				P.[DependentsMapperID],                                           -- [DependentsMapperID]
				P.[MapperID],                                                     -- [MapperID]
				P.[LocationID],                                                   -- [LocationID]
				P.[OrgField2ID],                                                  -- [OrgField2ID]
				P.[eeEventsID],                                                   -- [eeEventsID]
				P.[SSN],                                                          -- [SSN]
				P.[CONTROL],                                                      -- [CONTROL]
				P.[LAST],                                                         -- [LAST]
				P.[FIRST],                                                        -- [FIRST]
				P.[MID],                                                          -- [MID]
				P.[COCODE],                                                       -- [COCODE]
				P.[CO_BRCD],                                                      -- [CO_BRCD]
				P.[SEX],                                                          -- [SEX]
				P.[TITLE],                                                        -- [TITLE]
				P.[RELATION],                                                     -- [RELATION]
				P.[FAM_SSN],                                                      -- [FAM_SSN]
				P.[DOB],                                                          -- [DOB]
				P.[LOSS_OF_C],                                                    -- [LOSS_OF_C]
				P.[EVENT_DATE],                                                   -- [EVENT_DATE]
				P.[QUAL_EVENT],                                                   -- [QUAL_EVENT]
				P.[ADDRESS],                                                      -- [ADDRESS]
				P.[CITY],                                                         -- [CITY]
				P.[STATE],                                                        -- [STATE]
				P.[ZIP],                                                          -- [ZIP]
				P.[FIELD20],                                                      -- [FIELD20]
				P.[FIELD21],                                                      -- [FIELD21]
				P.[FIELD22],                                                      -- [FIELD22]
				P.[FIELD23],                                                      -- [FIELD23]
				P.[FIELD24],                                                      -- [FIELD24]
				P.[FIELD25],                                                      -- [FIELD25]
				P.[FIELD26],                                                      -- [FIELD26]
				P.[FIELD27],                                                      -- [FIELD27]
				P.[FIELD28],                                                      -- [FIELD28]
				P.[FIELD29],                                                      -- [FIELD29]
				P.[FIELD30],                                                      -- [FIELD30]
				P.[FIELD31],                                                      -- [FIELD31]
				P.[FIELD32],                                                      -- [FIELD32]
				P.[FIELD33],                                                      -- [FIELD33]
				P.[FIELD34],                                                      -- [FIELD34]
				P.[FIELD35],                                                      -- [FIELD35]
				P.[FIELD36],                                                      -- [FIELD36]
				P.[FIELD37],                                                      -- [FIELD37]
				P.[FIELD38],                                                      -- [FIELD38]
				P.[FIELD39],                                                      -- [FIELD39]
				P.[NOTE_DATE],                                                    -- [NOTE_DATE]
				P.[QUAL_ADD2],                                                    -- [QUAL_ADD2]
				P.[FIELD42],                                                      -- [FIELD42]
				P.[FIELD43],                                                      -- [FIELD43]
				P.[FIELD44],                                                      -- [FIELD44]
				P.[FIELD45],                                                      -- [FIELD45]
				P.[FIELD46],                                                      -- [FIELD46]
				P.[FIELD47],                                                      -- [FIELD47]
				P.[FIELD48],                                                      -- [FIELD48]
				P.[FIELD49],                                                      -- [FIELD49]
				P.[FIELD50],                                                      -- [FIELD50]
				P.[FIELD51],                                                      -- [FIELD51]
				P.[FIELD52],                                                      -- [FIELD52]
				P.[FIELD53],                                                      -- [FIELD53]
				P.[FIELD54],                                                      -- [FIELD54]
				P.[FIELD55],                                                      -- [FIELD55]
				P.[FIELD56],                                                      -- [FIELD56]
				P.[FIELD57],                                                      -- [FIELD57]
				P.[FIELD58],                                                      -- [FIELD58]
				P.[HIRE_DATE],                                                    -- [HIRE_DATE]
				P.[FIELD60],                                                      -- [FIELD60]
				P.[FIELD61],                                                      -- [FIELD61]
				P.[FIELD62],                                                      -- [FIELD62]
				P.[FIELD63],                                                      -- [FIELD63]
				P.[FIELD64],                                                      -- [FIELD64]
				P.[FIELD65],                                                      -- [FIELD65]
				P.[FIELD66],                                                      -- [FIELD66]
				P.[FIELD67],                                                      -- [FIELD67]
				P.[FIELD68],                                                      -- [FIELD68]
				P.[FIELD69],                                                      -- [FIELD69]
				P.[FIELD70],                                                      -- [FIELD70]
				P.[FIELD71],                                                      -- [FIELD71]
				P.[FIELD72],                                                      -- [FIELD72]
				P.[FIELD73],                                                      -- [FIELD73]
				P.[FIELD74],                                                      -- [FIELD74]
				P.[FIELD75],                                                      -- [FIELD75]
				P.[FIELD76],                                                      -- [FIELD76]
				P.[FIELD77],                                                      -- [FIELD77]
				P.[FIELD78],                                                      -- [FIELD78]
				P.[FIELD79],                                                      -- [FIELD79]
				P.[FIELD80],                                                      -- [FIELD80]
				P.[FIELD81],                                                      -- [FIELD81]
				P.[FIELD82],                                                      -- [FIELD82]
				P.[FIELD83],                                                      -- [FIELD83]
				P.[FIELD84],                                                      -- [FIELD84]
				P.[FIELD85],                                                      -- [FIELD85]
				P.[FIELD86],                                                      -- [FIELD86]
				P.[FIELD87],                                                      -- [FIELD87]
				P.[FIELD88],                                                      -- [FIELD88]
				P.[FIELD89],                                                      -- [FIELD89]
				P.[FIELD90],                                                      -- [FIELD90]
				P.[FIELD91],                                                      -- [FIELD91]
				P.[FIELD92],                                                      -- [FIELD92]
				P.[FIELD93],                                                      -- [FIELD93]
				P.[FIELD94],                                                      -- [FIELD94]
				P.[FIELD95],                                                      -- [FIELD95]
				P.[FIELD96],                                                      -- [FIELD96]
				P.[FIELD97],                                                      -- [FIELD97]
				P.[FIELD98],                                                      -- [FIELD98]
				P.[FIELD99],                                                      -- [FIELD99]
				P.[FIELD100],                                                     -- [FIELD100]
				P.[FIELD101],                                                     -- [FIELD101]
				P.[FIELD102],                                                     -- [FIELD102]
				P.[FIELD103],                                                     -- [FIELD103]
				P.[FIELD104],                                                     -- [FIELD104]
				P.[ProductBAFFCode],                                              -- [ProductBAFFCode]
				P.[OptionBAFFCode],                                               -- [OptionBAFFCode]
				P.[CoverageLevelBAFFCode],                                        -- [CoverageLevelBAFFCode]
				P.[AdditionalInformation],                                        -- [AdditionalInformation]
				P.[PLAN_1],                                                       -- [PLAN_1]
				P.[ELIG_1],                                                       -- [ELIG_1]
				P.[PLAN_2],                                                       -- [PLAN_2]
				P.[ELIG_2],                                                       -- [ELIG_2]
				P.[PLAN_3],                                                       -- [PLAN_3]
				P.[ELIG_3],                                                       -- [ELIG_3]
				P.[PLAN_4],                                                       -- [PLAN_4]
				P.[ELIG_4],                                                       -- [ELIG_4]
				P.[PLAN_5],                                                       -- [PLAN_5]
				P.[ELIG_5],                                                       -- [ELIG_5]
				P.[PLAN_6],                                                       -- [PLAN_6]
				P.[ELIG_6],                                                       -- [ELIG_6]
				P.[PLAN_7],                                                       -- [PLAN_7]
				P.[ELIG_7],                                                       -- [ELIG_7]
				P.[PLAN_8],                                                       -- [PLAN_8]
				P.[ELIG_8],                                                       -- [ELIG_8]
				P.[PLAN_9],                                                       -- [PLAN_9]
				P.[ELIG_9],                                                       -- [ELIG_9]
				P.[FLEX],                                                         -- [FLEX]
				P.[ProductBAFFCode1],                                             -- [ProductBAFFCode1]
				P.[ProductBAFFCode2],                                             -- [ProductBAFFCode2]
				P.[ProductBAFFCode3],                                             -- [ProductBAFFCode3]
				P.[OptionBAFFCode1],                                              -- [OptionBAFFCode1]
				P.[OptionBAFFCode2],                                              -- [OptionBAFFCode2]
				P.[OptionBAFFCode3],                                              -- [OptionBAFFCode3]
				P.[CoverageLevelBAFFCode1],                                       -- [CoverageLevelBAFFCode1]
				P.[CoverageLevelBAFFCode2],                                       -- [CoverageLevelBAFFCode2]
				P.[CoverageLevelBAFFCode3],                                       -- [CoverageLevelBAFFCode3]
				P.[ProductBAFFCode19],                                            -- [ProductBAFFCode19]
				P.[OptionBAFFCode19],                                             -- [OptionBAFFCode19]
				P.[CoverageLevelBAFFCode19],                                      -- [CoverageLevelBAFFCode19]
				P.[TableRecordIDMedical],                                         -- [TableRecordIDMedical]
				P.[TableRecordIDDental],                                          -- [TableRecordIDDental]
				P.[TableRecordIDVision],                                          -- [TableRecordIDVision]
				P.[TableRecordIDFSA],                                             -- [TableRecordIDFSA]
				P.[ProductBAFFCode29],                                            -- [ProductBAFFCode29]
				P.[OptionBAFFCode29],                                             -- [OptionBAFFCode29]
				P.[CoverageLevelBAFFCode29],                                      -- [CoverageLevelBAFFCode29]
				P.[TableRecordIDEAP],                                             -- [TableRecordIDEAP]
				P.[CampusProductsID],                                             -- [CampusProductsID]
				P.[CampusOptionsID],                                              -- [CampusOptionsID]
				P.[CampuseeCoverageLevelsID],                                     -- [CampuseeCoverageLevelsID]
				P.[ProcessOrder],                                                 -- [ProcessOrder]
				P.[IncludeInFile],                                                -- [IncludeInFile]
				P.[ArchiveData],                                                  -- [ArchiveData]
				P.[ErrorFlag],                                                           -- [ErrorFlag]
				P.[ActionFlag]                                                            -- [ActionFlag]

		FROM	ArchiveDataOutEuroC06BeniSourceCOBRAPQBHistory AS P
		WHERE	[mapJobsID] = @intJobsID
		AND		[mapFileLoadLogID] >= 18437
		)


--Purge the data for the load
DELETE	tn
FROM	DataOutEuroC06BeniSourceCOBRAFamilyMember AS tn
WHERE	[mapJobsID] = @intJobsID


/************************************************************
--Insert the PERSON Data into  -- DataOutEuroC06BeniSourceCOBRAFamilyMember --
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
		[CONTROL],
		[LAST],
		[FIRST],
		[MID],
		[COCODE],
		[CO_BRCD],
		[SEX],
		[TITLE],
		[RELATION],
		[FAM_SSN],
		[DOB],
		[FIELD13],
		[FIELD14],
		[FIELD15],
		[FIELD16],
		[FIELD17],
		[FIELD18],
		[FIELD19],
		[FIELD20],
		[FIELD21],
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
		[PLAN_6],
		[ELIG_6],
		[PLAN_7],
		[ELIG_7],
		[PLAN_8],
		[ELIG_8],
		[PLAN_9],
		[ELIG_9],
		[FIELD40],
		[FIELD41],
		[FIELD42],
		[FIELD43],
		[FIELD44],
		[FIELD45],
		[FIELD46],
		[FIELD47],
		[FIELD48],
		[FIELD49],
		[FIELD50],
		[FIELD51],
		[FIELD52],
		[FIELD53],
		[FIELD54],
		[FIELD55],
		[FIELD56],
		[FIELD57],
		[FIELD58],
		[FIELD59],
		[FIELD60],
		[FIELD61],
		[FIELD62],
		[FIELD63],
		[FIELD64],
		[FIELD65],
		[FIELD66],
		[FIELD67],
		[FIELD68],
		[FIELD69],
		[FIELD70],
		[FIELD71],
		[FIELD72],
		[FIELD73],
		[FIELD74],
		[FIELD75],
		[FIELD76],
		[FIELD77],
		[FIELD78],
		[FIELD79],
		[FIELD80],
		[FIELD81],
		[FIELD82],
		[FIELD83],
		[FIELD84],
		[FIELD85],
		[FIELD86],
		[FIELD87],
		[FIELD88],
		[FIELD89],
		[FIELD90],
		[FIELD91],
		[FIELD92],
		[FIELD93],
		[FIELD94],
		[FIELD95],
		[FIELD96],
		[FIELD97],
		[FIELD98],
		[FIELD99],
		[FIELD100],
		[FIELD101],
		[FIELD102],
		[FIELD103],
		[FIELD104],
		[ProductBAFFCode],
		[OptionBAFFCode],
		[CoverageLevelBAFFCode],
		[AdditionalInformation],
		[ProductBAFFCode1],
		[ProductBAFFCode2],
		[ProductBAFFCode3],
		[OptionBAFFCode1],
		[OptionBAFFCode2],
		[OptionBAFFCode3],
		[CoverageLevelBAFFCode1],
		[CoverageLevelBAFFCode2],
		[CoverageLevelBAFFCode3],
		[CampusProductsID],
		[CampusOptionsID],
		[CampuseeCoverageLevelsID],
		[ProcessOrder],
		[IncludeInFile],
		[ArchiveData],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT DISTINCT
				P.[mapEmployersID],                                               -- [mapEmployersID]
				P.[mapJobsID],                                                    -- [mapJobsID]
				P.[mapFileLoadLogID],                                             -- [mapFileLoadLogID]
				--RecordID,                                                     -- [RecordID]
				P.[PersonsID],                                                    -- [PersonsID]
				P.[SubscriberMapperID],                                           -- [SubscriberMapperID]
				P.[IsSubscriber],                                                 -- [IsSubscriber]
				P.[PersonsMapperID],                                              -- [PersonsMapperID]
				P.[DependentsMapperID],                                           -- [DependentsMapperID]
				P.[MapperID],                                                     -- [MapperID]
				P.[SSN],                                                          -- [SSN]
				P.[CONTROL],                                                      -- [CONTROL]
				P.[LAST],                                                         -- [LAST]
				P.[FIRST],                                                        -- [FIRST]
				P.[MID],                                                          -- [MID]
				P.[COCODE],                                                       -- [COCODE]
				P.[CO_BRCD],                                                      -- [CO_BRCD]
				P.[SEX],                                                          -- [SEX]
				P.[TITLE],                                                        -- [TITLE]
				P.[RELATION],                                                     -- [RELATION]
				P.[FAM_SSN],                                                      -- [FAM_SSN]
				P.[DOB],                                                          -- [DOB]
				P.[FIELD13],                                                      -- [FIELD13]
				P.[FIELD14],                                                      -- [FIELD14]
				P.[FIELD15],                                                      -- [FIELD15]
				P.[FIELD16],                                                      -- [FIELD16]
				P.[FIELD17],                                                      -- [FIELD17]
				P.[FIELD18],                                                      -- [FIELD18]
				P.[FIELD19],                                                      -- [FIELD19]
				P.[FIELD20],                                                      -- [FIELD20]
				P.[FIELD21],                                                      -- [FIELD21]
				P.[PLAN_1],                                                       -- [PLAN_1]
				P.[ELIG_1],                                                       -- [ELIG_1]
				P.[PLAN_2],                                                       -- [PLAN_2]
				P.[ELIG_2],                                                       -- [ELIG_2]
				P.[PLAN_3],                                                       -- [PLAN_3]
				P.[ELIG_3],                                                       -- [ELIG_3]
				P.[PLAN_4],                                                       -- [PLAN_4]
				P.[ELIG_4],                                                       -- [ELIG_4]
				P.[PLAN_5],                                                       -- [PLAN_5]
				P.[ELIG_5],                                                       -- [ELIG_5]
				P.[PLAN_6],                                                       -- [PLAN_6]
				P.[ELIG_6],                                                       -- [ELIG_6]
				P.[PLAN_7],                                                       -- [PLAN_7]
				P.[ELIG_7],                                                       -- [ELIG_7]
				P.[PLAN_8],                                                       -- [PLAN_8]
				P.[ELIG_8],                                                       -- [ELIG_8]
				P.[PLAN_9],                                                       -- [PLAN_9]
				P.[ELIG_9],                                                       -- [ELIG_9]
				P.[FIELD40],                                                      -- [FIELD40]
				P.[FIELD41],                                                      -- [FIELD41]
				P.[FIELD42],                                                      -- [FIELD42]
				P.[FIELD43],                                                      -- [FIELD43]
				P.[FIELD44],                                                      -- [FIELD44]
				P.[FIELD45],                                                      -- [FIELD45]
				P.[FIELD46],                                                      -- [FIELD46]
				P.[FIELD47],                                                      -- [FIELD47]
				P.[FIELD48],                                                      -- [FIELD48]
				P.[FIELD49],                                                      -- [FIELD49]
				P.[FIELD50],                                                      -- [FIELD50]
				P.[FIELD51],                                                      -- [FIELD51]
				P.[FIELD52],                                                      -- [FIELD52]
				P.[FIELD53],                                                      -- [FIELD53]
				P.[FIELD54],                                                      -- [FIELD54]
				P.[FIELD55],                                                      -- [FIELD55]
				P.[FIELD56],                                                      -- [FIELD56]
				P.[FIELD57],                                                      -- [FIELD57]
				P.[FIELD58],                                                      -- [FIELD58]
				P.[FIELD59],                                                      -- [FIELD59]
				P.[FIELD60],                                                      -- [FIELD60]
				P.[FIELD61],                                                      -- [FIELD61]
				P.[FIELD62],                                                      -- [FIELD62]
				P.[FIELD63],                                                      -- [FIELD63]
				P.[FIELD64],                                                      -- [FIELD64]
				P.[FIELD65],                                                      -- [FIELD65]
				P.[FIELD66],                                                      -- [FIELD66]
				P.[FIELD67],                                                      -- [FIELD67]
				P.[FIELD68],                                                      -- [FIELD68]
				P.[FIELD69],                                                      -- [FIELD69]
				P.[FIELD70],                                                      -- [FIELD70]
				P.[FIELD71],                                                      -- [FIELD71]
				P.[FIELD72],                                                      -- [FIELD72]
				P.[FIELD73],                                                      -- [FIELD73]
				P.[FIELD74],                                                      -- [FIELD74]
				P.[FIELD75],                                                      -- [FIELD75]
				P.[FIELD76],                                                      -- [FIELD76]
				P.[FIELD77],                                                      -- [FIELD77]
				P.[FIELD78],                                                      -- [FIELD78]
				P.[FIELD79],                                                      -- [FIELD79]
				P.[FIELD80],                                                      -- [FIELD80]
				P.[FIELD81],                                                      -- [FIELD81]
				P.[FIELD82],                                                      -- [FIELD82]
				P.[FIELD83],                                                      -- [FIELD83]
				P.[FIELD84],                                                      -- [FIELD84]
				P.[FIELD85],                                                      -- [FIELD85]
				P.[FIELD86],                                                      -- [FIELD86]
				P.[FIELD87],                                                      -- [FIELD87]
				P.[FIELD88],                                                      -- [FIELD88]
				P.[FIELD89],                                                      -- [FIELD89]
				P.[FIELD90],                                                      -- [FIELD90]
				P.[FIELD91],                                                      -- [FIELD91]
				P.[FIELD92],                                                      -- [FIELD92]
				P.[FIELD93],                                                      -- [FIELD93]
				P.[FIELD94],                                                      -- [FIELD94]
				P.[FIELD95],                                                      -- [FIELD95]
				P.[FIELD96],                                                      -- [FIELD96]
				P.[FIELD97],                                                      -- [FIELD97]
				P.[FIELD98],                                                      -- [FIELD98]
				P.[FIELD99],                                                      -- [FIELD99]
				P.[FIELD100],                                                     -- [FIELD100]
				P.[FIELD101],                                                     -- [FIELD101]
				P.[FIELD102],                                                     -- [FIELD102]
				P.[FIELD103],                                                     -- [FIELD103]
				P.[FIELD104],                                                     -- [FIELD104]
				P.[ProductBAFFCode],                                              -- [ProductBAFFCode]
				P.[OptionBAFFCode],                                               -- [OptionBAFFCode]
				P.[CoverageLevelBAFFCode],                                        -- [CoverageLevelBAFFCode]
				P.[AdditionalInformation],                                        -- [AdditionalInformation]
				P.[ProductBAFFCode1],                                             -- [ProductBAFFCode1]
				P.[ProductBAFFCode2],                                             -- [ProductBAFFCode2]
				P.[ProductBAFFCode3],                                             -- [ProductBAFFCode3]
				P.[OptionBAFFCode1],                                              -- [OptionBAFFCode1]
				P.[OptionBAFFCode2],                                              -- [OptionBAFFCode2]
				P.[OptionBAFFCode3],                                              -- [OptionBAFFCode3]
				P.[CoverageLevelBAFFCode1],                                       -- [CoverageLevelBAFFCode1]
				P.[CoverageLevelBAFFCode2],                                       -- [CoverageLevelBAFFCode2]
				P.[CoverageLevelBAFFCode3],                                       -- [CoverageLevelBAFFCode3]
				P.[CampusProductsID],                                             -- [CampusProductsID]
				P.[CampusOptionsID],                                              -- [CampusOptionsID]
				P.[CampuseeCoverageLevelsID],                                     -- [CampuseeCoverageLevelsID]
				P.[ProcessOrder],                                                 -- [ProcessOrder]
				P.[IncludeInFile],                                                -- [IncludeInFile]
				P.[ArchiveData],                                                  -- [ArchiveData]
				P.[ErrorFlag],                                                           -- [ErrorFlag]
				P.[ActionFlag]                                                            -- [ActionFlag]

		FROM	ArchiveDataOutEuroC06BeniSourceCOBRAFamilyMemberHistory AS P
		WHERE	[mapJobsID] = @intJobsID
		AND		[mapFileLoadLogID] >= 18437
		)


--Purge the data for the load
DELETE	tn
FROM	DataOutEuroC06BeniSourceCOBRADOL AS tn
WHERE	[mapJobsID] = @intJobsID


/************************************************************
--Insert the PERSON Data into  -- DataOutEuroC06BeniSourceCOBRADOL --
************************************************************/
INSERT	INTO DataOutEuroC06BeniSourceCOBRADOL(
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
		[LocationID],
		[OrgField2ID],
		[SSN],
		[CONTROL],
		[LAST],
		[FIRST],
		[MID],
		[COCODE],
		[CO_BRCD],
		[SEX],
		[TITLE],
		[RELATION],
		[FAM_SSN],
		[DOB],
		[ADDRESS],
		[CITY],
		[STATE],
		[ZIP],
		[PHONE],
		[EMP_ID],
		[ADDRESS2],
		[FIELD20],
		[FIELD21],
		[FIELD22],
		[FIELD23],
		[FIELD24],
		[FIELD25],
		[FIELD26],
		[ProductBAFFCode],
		[OptionBAFFCode],
		[CoverageLevelBAFFCode],
		[AdditionalInformation],
		[CampusProductsID],
		[CampusOptionsID],
		[CampuseeCoverageLevelsID],
		[ProcessOrder],
		[IncludeInFile],
		[ArchiveData],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT DISTINCT
				P.[mapEmployersID],                                               -- [mapEmployersID]
				P.[mapJobsID],                                                    -- [mapJobsID]
				P.[mapFileLoadLogID],                                             -- [mapFileLoadLogID]
				--RecordID,                                                     -- [RecordID]
				P.[PersonsID],                                                    -- [PersonsID]
				P.[SubscriberMapperID],                                           -- [SubscriberMapperID]
				P.[IsSubscriber],                                                 -- [IsSubscriber]
				P.[PersonsMapperID],                                              -- [PersonsMapperID]
				P.[DependentsMapperID],                                           -- [DependentsMapperID]
				P.[MapperID],                                                     -- [MapperID]
				P.[LocationID],                                                   -- [LocationID]
				P.[OrgField2ID],                                                  -- [OrgField2ID]
				P.[SSN],                                                          -- [SSN]
				P.[CONTROL],                                                      -- [CONTROL]
				P.[LAST],                                                         -- [LAST]
				P.[FIRST],                                                        -- [FIRST]
				P.[MID],                                                          -- [MID]
				P.[COCODE],                                                       -- [COCODE]
				P.[CO_BRCD],                                                      -- [CO_BRCD]
				P.[SEX],                                                          -- [SEX]
				P.[TITLE],                                                        -- [TITLE]
				P.[RELATION],                                                     -- [RELATION]
				P.[FAM_SSN],                                                      -- [FAM_SSN]
				P.[DOB],                                                          -- [DOB]
				P.[ADDRESS],                                                      -- [ADDRESS]
				P.[CITY],                                                         -- [CITY]
				P.[STATE],                                                        -- [STATE]
				P.[ZIP],                                                          -- [ZIP]
				P.[PHONE],                                                        -- [PHONE]
				P.[EMP_ID],                                                       -- [EMP_ID]
				P.[ADDRESS2],                                                     -- [ADDRESS2]
				P.[FIELD20],                                                      -- [FIELD20]
				P.[FIELD21],                                                      -- [FIELD21]
				P.[FIELD22],                                                      -- [FIELD22]
				P.[FIELD23],                                                      -- [FIELD23]
				P.[FIELD24],                                                      -- [FIELD24]
				P.[FIELD25],                                                      -- [FIELD25]
				P.[FIELD26],                                                      -- [FIELD26]
				P.[ProductBAFFCode],                                              -- [ProductBAFFCode]
				P.[OptionBAFFCode],                                               -- [OptionBAFFCode]
				P.[CoverageLevelBAFFCode],                                        -- [CoverageLevelBAFFCode]
				P.[AdditionalInformation],                                        -- [AdditionalInformation]
				P.[CampusProductsID],                                             -- [CampusProductsID]
				P.[CampusOptionsID],                                              -- [CampusOptionsID]
				P.[CampuseeCoverageLevelsID],                                     -- [CampuseeCoverageLevelsID]
				P.[ProcessOrder],                                                 -- [ProcessOrder]
				P.[IncludeInFile],                                                -- [IncludeInFile]
				P.[ArchiveData],                                                  -- [ArchiveData]
				P.[ErrorFlag],                                                           -- [ErrorFlag]
				P.[ActionFlag]                                                            -- [ActionFlag]
		FROM	ArchiveDataOutEuroC06BeniSourceCOBRADOLHistory AS P
		WHERE	[mapJobsID] = @intJobsID
		AND		[mapFileLoadLogID] >= 18437
		)
	
	

--Purge the data for the load
DELETE	tn
FROM	DataOutEuroC06BeniSourceCOBRADOLFM AS tn
WHERE	[mapJobsID] = @intJobsID


/************************************************************
--Insert the PERSON Data into  -- DataOutEuroC06BeniSourceCOBRADOLFM --
************************************************************/
INSERT	INTO DataOutEuroC06BeniSourceCOBRADOLFM(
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
		[CONTROL],
		[LAST],
		[FIRST],
		[MID],
		[COCODE],
		[CO_BRCD],
		[SEX],
		[TITLE],
		[RELATION],
		[FAM_SSN],
		[DOB],
		[ADDRESS],
		[CITY],
		[STATE],
		[ZIP],
		[PHONE],
		[EMP_ID],
		[ADDRESS2],
		[FIELD20],
		[FIELD21],
		[FIELD22],
		[FIELD23],
		[FIELD24],
		[FIELD25],
		[FIELD26],
		[ProductBAFFCode],
		[OptionBAFFCode],
		[CoverageLevelBAFFCode],
		[AdditionalInformation],
		[CampusProductsID],
		[CampusOptionsID],
		[CampuseeCoverageLevelsID],
		[ProcessOrder],
		[IncludeInFile],
		[ArchiveData],
		[ErrorFlag],
		[ActionFlag]

		)
		(
		SELECT DISTINCT
				P.[mapEmployersID],                                               -- [mapEmployersID]
				P.[mapJobsID],                                                    -- [mapJobsID]
				P.[mapFileLoadLogID],                                             -- [mapFileLoadLogID]
				--RecordID,                                                     -- [RecordID]
				P.[PersonsID],                                                    -- [PersonsID]
				P.[SubscriberMapperID],                                           -- [SubscriberMapperID]
				P.[IsSubscriber],                                                 -- [IsSubscriber]
				P.[PersonsMapperID],                                              -- [PersonsMapperID]
				P.[DependentsMapperID],                                           -- [DependentsMapperID]
				P.[MapperID],                                                     -- [MapperID]
				P.[SSN],                                                          -- [SSN]
				P.[CONTROL],                                                      -- [CONTROL]
				P.[LAST],                                                         -- [LAST]
				P.[FIRST],                                                        -- [FIRST]
				P.[MID],                                                          -- [MID]
				P.[COCODE],                                                       -- [COCODE]
				P.[CO_BRCD],                                                      -- [CO_BRCD]
				P.[SEX],                                                          -- [SEX]
				P.[TITLE],                                                        -- [TITLE]
				P.[RELATION],                                                     -- [RELATION]
				P.[FAM_SSN],                                                      -- [FAM_SSN]
				P.[DOB],                                                          -- [DOB]
				P.[ADDRESS],                                                      -- [ADDRESS]
				P.[CITY],                                                         -- [CITY]
				P.[STATE],                                                        -- [STATE]
				P.[ZIP],                                                          -- [ZIP]
				P.[PHONE],                                                        -- [PHONE]
				P.[EMP_ID],                                                       -- [EMP_ID]
				P.[ADDRESS2],                                                     -- [ADDRESS2]
				P.[FIELD20],                                                      -- [FIELD20]
				P.[FIELD21],                                                      -- [FIELD21]
				P.[FIELD22],                                                      -- [FIELD22]
				P.[FIELD23],                                                      -- [FIELD23]
				P.[FIELD24],                                                      -- [FIELD24]
				P.[FIELD25],                                                      -- [FIELD25]
				P.[FIELD26],                                                      -- [FIELD26]
				P.[ProductBAFFCode],                                              -- [ProductBAFFCode]
				P.[OptionBAFFCode],                                               -- [OptionBAFFCode]
				P.[CoverageLevelBAFFCode],                                        -- [CoverageLevelBAFFCode]
				P.[AdditionalInformation],                                        -- [AdditionalInformation]
				P.[CampusProductsID],                                             -- [CampusProductsID]
				P.[CampusOptionsID],                                              -- [CampusOptionsID]
				P.[CampuseeCoverageLevelsID],                                     -- [CampuseeCoverageLevelsID]
				P.[ProcessOrder],                                                 -- [ProcessOrder]
				P.[IncludeInFile],                                                -- [IncludeInFile]
				P.[ArchiveData],                                                  -- [ArchiveData]
				P.[ErrorFlag],                                                           -- [ErrorFlag]
				P.[ActionFlag]                                                            -- [ActionFlag]
		FROM	ArchiveDataOutEuroC06BeniSourceCOBRADOLFMHistory AS P
		WHERE	[mapJobsID] = @intJobsID
		AND		[mapFileLoadLogID] >= 18437
		)



go
dba.stagetodbo
go
