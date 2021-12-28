   
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_get_BAFF_Standard_Tables]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_get_BAFF_Standard_Tables]
GO



CREATE PROCEDURE [dbo].[sp_get_BAFF_Standard_Tables]
								(
								@intEmployersID 		as int, 
								@intJobsID 				as int,
								@intFileLoadLogID		as int,
								@varLSPrefix			as varchar(500),
								@intNextYearMode		as int,
								@intCampusEmployersID	as int,
								@intIncludePendingApp	as int = 0
								)

AS


/******************************************************************
Purpose :	This Proc will extract the Common Tables for BAFF

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Christopher Richards		$Date

History:	Christopher Richards		$Date
			
			Thuy Bui					08/28/2003		Added logic for ConsolidatePayroll
														We now can send data according to dates set up in the payroll 
														table

			Thuy Bui					02/24/2005		Added code for PERA

			Nathan Johnson				03/17/2005		Changed the Consolidation SP's to use the @intJobsID parameter, 
														for Concurrency.

			Thuy Bui					06/06/2005		Corrected bug regarding PERA. It was not pulling DC data.
			
			Thuy Bui					06/14/2005		5.5
			
			Richard W. Collins			11/23/2005		Added code to support Registry Key 'ConsolidateUpToDate'
			
Notes:		

Sample:

exec 	sp_get_BAFF_Standard_Tables	54, 211, -1, '[192.168.2.26].[V45_Campus_Mapper_Test].[dbo].', 0, 6
*******************************************************************/

DECLARE	@intError		int

DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

DECLARE	@varReturn		varchar(50)
DECLARE	@dteForSP 		datetime
DECLARE	@varSQL			varchar(2000)
DECLARE	@varDirection	varchar(50)

DECLARE	@varPERA		varchar(50)
DECLARE	@intPERA		int

/*							
DECLARE	@intEmployersID 		int,
		@intJobsID 				int,
		@intFileLoadLogID		int,
		@varLSPrefix			varchar(500),
		@intNextYearMode		int,
		@intCampusEmployersID	int

SELECT	@intEmployersID 		= 54,
		@intJobsID 				= 211,
		@intFileLoadLogID 		= -1,
		@varLSPrefix 			= '[192.168.2.26].[V45_Campus_Mapper_Test].[dbo].',
		@intNextYearMode 		= 0,
		@intCampusEmployersID 	= 6
*/


--See what date we should be using for the consolidation
exec	sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'ConsolidatePlusMonth', @varReturn OUTPUT


--	See if we should be using consolidation for PERA
exec	sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'ConsolidatePERA', @varPERA 	OUTPUT

SET @intPERA = CAST(ISNULL(@varPERA, '0') AS int)


IF	@varReturn IS NOT NULL
	BEGIN
		IF	ISNUMERIC(@varReturn) = 1 
			SET	@dteForSP = DATEADD(m, CAST(@varReturn as int), GETDATE())
		ELSE
			BEGIN
				SET		@intError = 2
				GOTO 	ERRORHANDLER
			END
	END
ELSE
	BEGIN
		exec	sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'ConsolidatePlusDay', @varReturn OUTPUT

		IF	@varReturn IS NOT NULL
			BEGIN
				IF	ISNUMERIC(@varReturn) = 1 
					SET	@dteForSP = DATEADD(d, CAST(@varReturn as int), GETDATE())
				ELSE
					BEGIN
						SET		@intError = 3
						GOTO 	ERRORHANDLER
					END
			END
		ELSE
			BEGIN
				exec	sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'ConsolidatePayroll', @varReturn OUTPUT

				IF	@varReturn IS NOT NULL
					BEGIN
						IF	ISNUMERIC(@varReturn) = 1 
							SELECT	TOP 1 
									@dteForSP = CAL.[PayrollSnapDate]
							FROM  	camPayCalendar AS CAL
							 		INNER JOIN camPayCycle CYC ON CAL.[PayCycleID] = CYC.[PayCycleID]
							WHERE 	CYC.[EmployerKey] = @varReturn
							AND  	PayrollFeedDate <= GETDATE()
							ORDER BY 
									PayrollFeedDate DESC
						ELSE
							BEGIN
								SET		@intError = 4
								GOTO 	ERRORHANDLER
							END
					END
				ELSE
					SET	@dteForSP = GETDATE()
			END
	END


DECLARE	@varUpToDate	varchar(50)
--	See if we should consolidate up to a certain date.
exec	sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'ConsolidateUpToDate', @varUpToDate 	OUTPUT

IF ISNULL(@varUpToDate,'') != ''
	BEGIN
		IF ISDATE(@varUpToDate) = 1
			SET @dteForSP = Cast(@varUpToDate as datetime)
		ELSE
			SET	@dteForSP = GetDate()
	END
	
/*************************************************************************
CAMPUS CLONE TABLES
Load the PersonCampus, PersonCoverageCampus.... Tables
*************************************************************************/
EXEC sp_dt_Out_GetCampusPersonTableEmployerKey_Truncate 		@intEmployersID, @intJobsID, @intFileLoadLogID
EXEC sp_dt_Out_GetCampusDependentsTableEmployerKey_Truncate 	@intEmployersID, @intJobsID, @intFileLoadLogID


/*************************************************************************
CONSOLIDATE CAMPUS TABLES
*************************************************************************/
/*************************************************************************
	CAMPUS CLONE TABLES
	Get the Consolidated Tables 

	** Get either the Consolidated Tables or the Normal Tables
		We put the Consolidate SP Next to the Pull to minimize risk
		of other processes stepping on each other
	--If NextYearMode = 2 then we use 1/1/NextYear
	--If NextYearMode = 1 then we pull NextYearTables
		
*************************************************************************/
/*************************************************************************
**************************************************************************
**************************************************************************
*************************************************************************/
-- *************   Consolidate PersonCoverage   ****************
DECLARE @vcIncludeTermedProduct	varchar(255)
DECLARE @iIncludeTermedProduct	int


EXEC	sp_mapGetDBRegValue	@intEmployersID, @intJobsID, 'IncludeTermedProduct', @vcIncludeTermedProduct OUTPUT

SET	@iIncludeTermedProduct = CAST(ISNULL(@vcIncludeTermedProduct, '0') AS int)

SET @intIncludePendingApp	=	ISNULL(@intIncludePendingApp, 0)


IF @intNextYearMode = 0
	BEGIN
		IF @intPERA = 1
			SET @varSQL = @varLSPrefix + '[eMap_ConsolidateCoveragePERA] ''' + CONVERT(varchar, @dteForSP, 101) + ''',' + CAST(@intCampusEmployersID as varchar)
		ELSE
			SET @varSQL = @varLSPrefix + '[eMap_ConsolidatePerAndAppPerCov] ''' + CONVERT(varchar, @dteForSP, 101) + ''',' + CAST(@intCampusEmployersID as varchar)+ ', ' + cast(@intJobsID as varchar) + ', ' + CAST(@intIncludePendingApp AS varchar) + ', ' + CAST(@iIncludeTermedProduct AS varchar)
			
		EXEC (@varSQL)
		

		-- *************   Pull Data    ****************
		IF @intPERA = 1
			EXEC sp_dt_Out_GetCampusConsolidatedPerCovTableEmployerKey_Truncate_PERA	@intEmployersID, @intJobsID, @intFileLoadLogID
		ELSE
			EXEC sp_dt_Out_GetCampusConsolidatedPerCovTableEmployerKey_Truncate			@intEmployersID, @intJobsID, @intFileLoadLogID
			

		-- *************   Consolidate DependentCoverage  ****************
		IF	@intIncludePendingApp = 1
			SET @varSQL = @varLSPrefix + '[eMap_ConsolidateDepAndAppDepCov] ''' + CONVERT(varchar, @dteForSP, 101) + ''',' + CAST(@intCampusEmployersID as varchar)+ ', ' + cast(@intJobsID as varchar) + ', 1'
		ELSE
			SET @varSQL = @varLSPrefix + '[eMap_ConsolidateDepAndAppDepCov] ''' + CONVERT(varchar, @dteForSP, 101) + ''',' + CAST(@intCampusEmployersID as varchar)+ ', ' + cast(@intJobsID as varchar)
			
		EXEC (@varSQL)
		

		-- *************   Pull Data    ****************
		EXEC sp_dt_Out_GetCampusConsolidatedDepCovTableEmployerKey_Truncate				@intEmployersID, @intJobsID, @intFileLoadLogID
	END
ELSE
	BEGIN
		--See if we are an inbound interface in NextYear - Wee need to Consolidate the Data for Current Year
		SELECT	@varDirection = UPPER(Direction)
		FROM	mapJobs
		WHERE	mapJobsID = @intJobsID


		IF	@varDirection = 'IN'
			BEGIN
				-- *************   Consolidate PersonCoverage  ****************
				SET @varSQL = @varLSPrefix + '[eMap_ConsolidatePerAndAppPerCov] ''' + CONVERT(varchar, @dteForSP, 101) + ''',' + CAST(@intCampusEmployersID as varchar)+ ', ' + cast(@intJobsID as varchar) + ', ' + CAST(@intIncludePendingApp AS varchar) + ', ' + CAST(@iIncludeTermedProduct AS varchar)
				EXEC (@varSQL)
				
				
				-- *************   Consolidate DependentCoverage  ****************
				SET @varSQL = @varLSPrefix + '[eMap_ConsolidateDepAndAppDepCov] ''' + CONVERT(varchar, @dteForSP, 101) + ''',' + CAST(@intCampusEmployersID as varchar)+ ', ' + cast(@intJobsID as varchar)
				EXEC (@varSQL)
			END

		EXEC sp_dt_Out_GetCampusNEXTYEARPersonCoverageTableEmployerKey_Truncate 	@intEmployersID, @intJobsID, @intFileLoadLogID
		EXEC sp_dt_Out_GetCampusNextYearDependentCoverageTableEmployerKey_Truncate	@intEmployersID, @intJobsID, @intFileLoadLogID
	END


--	Pending Records
EXEC sp_dt_Out_GetCampusPendingPerCovTableEmployerKey_Truncate					@intEmployersID, @intJobsID, @intFileLoadLogID, @intNextYearMode


--	Pending Records
EXEC sp_dt_Out_GetCampusPersonsLevelCoverageTableEmployerKey_Truncate			@intEmployersID, @intJobsID, @intFileLoadLogID, @intNextYearMode


-- *************   Pull Data    ****************
EXEC sp_dt_Out_GetCampusBeneficiaryCoveragePercentsTableEmployerKey_Truncate	@intEmployersID, @intJobsID, @intFileLoadLogID


--	Get the COBRA Information
EXEC sp_dt_Out_GetCampusCOBRATables				@intEmployersID, @intJobsID, @intFileLoadLogID, 0


--	Get DependentCOBCoverage information
EXEC sp_dt_Out_GetCampusDependentCOBCoverage	@intEmployersID, @intJobsID, @intFileLoadLogID, 0


--	Get NextYearSalaries information
EXEC sp_dt_Out_GetCampusNextYearSalaries		@intEmployersID, @intJobsID, @intFileLoadLogID, 0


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
			WHEN 1 THEN 'Error There was a Problem Getting the BAFF Standard BAFF Tables'
			WHEN 2 THEN 'Error The number stored in the mapEmployerRegistry Table was not Numeric for ConsolidatePlusMonth'
			WHEN 3 THEN 'Error The number stored in the mapEmployerRegistry Table was not Numeric for ConsolidatePlusDay'
			WHEN 4 THEN 'Error The number stored in the mapEmployerRegistry Table was not Numeric for ConsolidatePayroll'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

GO

