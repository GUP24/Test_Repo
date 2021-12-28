create procedure stage.sp_DATAOUT_FBO_Holman_C09_Ceridian_CobraServ (	@intEmployersID 	as int,
																		@intJobsID 			as int,
																		@intFileLoadLogID	as int
																	)

AS

/******************************************************************
Purpose :   This Proc will Extract the Ceridian CobraServer Information and
			put it into the Client COBRA Tables

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Thuy Bui				03/19/2004

History:	Thuy Bui				03/19/2004	Created

			Thuy Bui				12/23/2004	Updating Product ID for Basic Life it should be 13 not 7.

			Jason & Thuy			07/28/2005	Per QB #219: Adding new location codes to Mapping Table for DivCode and UnitCode.

			Anthony Bowman			03/31/2010	TD #3802:  Corrected nulling of valid UnitCode = 0.
Notes:		
*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)


/*
	DECLARE @intEmployersID as int
	DECLARE	@intJobsID 		as int
	
	SET @intEmployersID 	= 50
	SET @intJobsID 			= 490
*/

SET NOCOUNT ON


--Purge the data for the load
DELETE
FROM	DataOutFBOHolmanC09CeridianCobraServNoti
WHERE	mapJobsID = @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 1
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Insert the PERSON Data into  -- DataOutFBOHolmanC09CeridianCobraServNoti --
************************************************************/
INSERT	INTO DataOutFBOHolmanC09CeridianCobraServNoti(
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
		-- [AcctNum],
		[DivCode],
		[UnitCode],
		[SSN],
		[LName],
		[FName],
		[MI],
		[Street1],
		[Street2],
		[City],
		[State],
		[Zip],
		-- [Notification],
		[TermDate],
		-- [Filler],
		-- [Type],
		-- [GroupAmt],
		-- [ElectiveAmt],
		-- [TableRecordID],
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
				@intEmployersID,                                               -- [mapEmployersID]
				@intJobsID,                                                    -- [mapJobsID]
				@intFileLoadLogID,                                             -- [mapFileLoadLogID]
				--RecordID,                                                     -- [RecordID]
				P.[PersonsID],                                                    -- [PersonsID]
				P.[MapperID],                                           		-- [SubscriberMapperID]
				1,                                                 -- [IsSubscriber]
				P.[MapperID],                                              -- [PersonsMapperID]
				Null,                                           -- [DependentsMapperID]
				P.[MapperID],                                                     -- [MapperID]
				-- P.[AcctNum],                                                      -- [AcctNum]
				CASE
					WHEN SUBSTRING(EL.[EmployerKey], 4, 2) IN ('71', '72', '74', '75', '76', '81', '91') THEN
							SUBSTRING(EL.[EmployerKey], 4, 2)	
					ELSE 	SUBSTRING(EL.[EmployerKey], 3, 2)
				END,                                    							-- [DivCode]
				CASE
					WHEN SUBSTRING(EL.[EmployerKey], 4, 2) IN ('71', '72', '74', '75', '76', '81', '91') THEN NULL
							-- TD #3802 - Removed line below.  There are Valid UnitCode = 0
							--SUBSTRING(EL.[EmployerKey], 6, 1)	
					WHEN SUBSTRING(EL.[EmployerKey], 4, 2) = '60' THEN
							'1'	
					ELSE 	SUBSTRING(EL.[EmployerKey], 5, 1)
				END,                                    							-- [UnitCode]
				P.[SSN],                                                          -- [SSN]
				P.[LastName],                                                        -- [LName]
				P.[FirstName],                                                        -- [FName]
				P.[MiddleName],                                                           -- [MI]
				P.[Address],                                                      -- [Street1]
				P.[Address2],                                                      -- [Street2]
				P.[City],                                                         -- [City]
				P.[State],                                                        -- [State]
				P.[Zip],                                                          -- [Zip]
				-- P.[Notification],                                                        -- [Notification]
				PC.[CoverageEndDate],                                      		-- [TermDate]
				-- P.[Filler],                                                          -- [Filler]
				-- P.[Type],                                                         -- [Type]
				-- GroupAmt,                                                         -- [GroupAmt]
				-- P.[ElectiveAmt],                                                   -- [ElectiveAmt]
				-- NULL,                                          					-- [TableRecordID]
				-- CP.[EmployerKey],                                              -- [ProductBAFFCode]
				-- CO.[EmployerKey],                                               -- [OptionBAFFCode]
				-- PC.[eeCoverageLevelsID],                                        -- [CoverageLevelBAFFCode]
				-- P.[AdditionalInformation],                                        -- [AdditionalInformation]
				-- PC.[ProductsID],                                             -- [CampusProductsID]
				-- PC.[OptionsID],                                              -- [CampusOptionsID]
				-- PC.[eeCoverageLevelsID],                                     -- [CampuseeCoverageLevelsID]
				-- P.[ProcessOrder],                                                 -- [ProcessOrder]
				1,                                                -- [IncludeInFile]
				1,                                                  -- [ArchiveData]
				NULL,                                                           -- [ErrorFlag]
				NULL                                                            -- [ActionFlag]
		FROM 	Persons50 P 
				INNER JOIN PersonCoverage50 				AS PC	ON 	PC.[PersonsID] 				= P.[PersonsID]
																	AND	PC.[PersonsID] 				= PC.[PersonsID]
																	AND PC.[ProductsID] 			= PC.[ProductsID]
																	AND PC.[OptionsID] 				= PC.[OptionsID]
				INNER JOIN camEmployersLocation 			AS EL 	ON 	EL.[EmployersLocationID] 	= P.[EmployersLocationID]
				INNER JOIN camProducts 						AS CP 	ON 	CP.[ProductsID] 			= PC.[ProductsID]
				INNER JOIN camOptions 						AS CO	ON 	CO.[ProductsID] 			= PC.[ProductsID]
																	AND CO.[OptionsID] 				= PC.[OptionsID]
		WHERE	P.[mapJobsID] = @intJobsID
		AND		CP.[EmployerKey] IN ('13', '14', '16', '17')					-- 13 	== Basic Life
																				-- 14 	== Voluntary Life/AD&D Employee
																				-- 16 	== Voluntary Life/AD&D Spouse
																				-- 17 	== Voluntary Life/AD&D Child
		AND		CO.[OptOutFlag] = 0
		AND 	EL.[LocationFlag] = 0											-- Excluding Test Locations
		AND		(
					PC.[CoverageEndDate] IS NOT NULL AND
					CAST(PC.[CoverageEndDate] AS datetime) > CAST(CP.[ProductPlanStartDate] AS datetime)
				)
		)

IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 2
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Blank out UnitCode
************************************************************/
/************************************************************
	TD #3802 - TAB:  Removed because there are Valid Unit Codes
	that are 0's.  Moved Null to select statements above
	at first of procedure.
************************************************************/
/*
UPDATE	DO
SET		[UnitCode] = NULL
FROM	DataOutFBOHolmanC09CeridianCobraServNoti AS DO
WHERE	[mapJobsID] = @intJobsID
AND		[UnitCode] = '0'
*/

RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 	THEN 'Error There was a Problem deleting DataOutFBOHolmanC09CeridianCobraServNoti.'
			WHEN 2 	THEN 'Error There was a Problem inserting Employee to DataOutFBOHolmanC09CeridianCobraServNoti.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
