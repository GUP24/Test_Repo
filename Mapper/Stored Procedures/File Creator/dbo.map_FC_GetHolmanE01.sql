   
if exists (select * from sysobjects where id = object_id(N'[dbo].[map_FC_GetHolmanE01]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[map_FC_GetHolmanE01]
GO



CREATE PROCEDURE dbo.map_FC_GetHolmanE01
								(
								@intEmployersID 	as int, 
								@varLocationCode	as varchar(10) = NULL
								)


AS


/******************************************************************
Purpose :	This Proc will 

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Christopher Richards		$Date

History:	

Notes:		

Sample:

DECLARE	@varValue	varchar(255)

exec 	sp_$SPName 'BenefitAmericaTaxID', @varValue OUTPUT

SELECT	@varValue

*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)
DECLARE	@dteFirstDate	smalldatetime
DECLARE	@dte15thDate	smalldatetime
DECLARE	@dteLastDate	smalldatetime

DECLARE	@varEmployersID	varchar(30)

SET NOCOUNT ON

SET	@varEmployersID = CAST(@intEmployersID as varchar)

SET @dteFirstDate = CAST(DATEPART(mm,GETDATE()) as varchar) + '/1/' + CAST(DATEPART(yyyy,GETDATE()) as varchar)
SET	@dte15thDate = CAST(DATEPART(mm,GETDATE()) as varchar) + '/15/' + CAST(DATEPART(yyyy,GETDATE()) as varchar)
SET	@dteLastDate = DATEADD(mm,1,GETDATE())
SET	@dteLastDate = CAST(DATEPART(mm,@dteLastDate) as varchar) + '/1/' + CAST(DATEPART(yyyy,@dteLastDate) as varchar)
SET	@dteLastDate = DATEADD(day,-1,@dteLastDate)

/** Check to see if we are dealing with a specific location / or all locations **/
IF	@varLocationCode IS NULL
	BEGIN
		/*******************************
			ALL Locations 
		********************************/	
		SELECT 	substring(el.employerKey,3,3) as Division,
				p.SSN,
				p.LastName as [Last Name], 
				p.firstName as [First Name],
				p.middleName as [Middle Name],
				convert(varchar,pc.coverageChangeDate,101) as [Coverage Change Date],
				pd.productName as Product,
				o.optionName as [Option],
				ISNULL(ocl.coverageName,'') as [Coverage Level],
				CASE p.eePersonStatusID
					WHEN 17 THEN CASE WHEN PD.EmployerKey IN ('6','14','16','17','13','7') THEN 0.00
							ELSE pc.monthlyPremium
							END
					ELSE CASE WHEN PD.EmployerKey IN ('19','20') THEN PC.MonthlyCostPre
						ELSE pc.monthlyPremium
						END
					END	as [Monthly Premium],
				pc.Volume
		FROM 	EmployersLocation el 
				inner join persons p on el.employersLocationID=p.employersLocationID
				inner join payCycle cyc on p.PayCycleID = cyc.PayCycleID
				inner join personCoverage pc on p.personsID=pc.personsID
				inner join Employers e on el.employersID=e.employersID
				inner join Products pd on pc.productsID=pd.productsID
				inner join Options o on pc.optionsID=o.optionsID
				left join OptionsCoverageLevels ocl on pc.eeCoverageLevelsID=ocl.eeCoverageLevelsID
													and pc.optionsID=ocl.optionsID
		WHERE 	e.employerKey=@varEmployersID 
		AND		PC.CoverageBeginDate != ISNULL(PC.CoverageEndDate,DATEADD(day,1,PC.CoverageBeginDate))
		AND		pc.CoverageBeginDate <= @dte15thDate
		AND		(
					PC.CoverageEndDate IS NULL
				OR	PC.CoverageEndDate >= @dte15thDate
				)
		and 	o.optOutFlag != 1 
		and 	o.carriersID != 39
		ORDER BY 
				p.lastName, 
				p.firstName, 
				p.SSN, 
				pd.productName
	
	END
ELSE
	BEGIN
	
		/*******************************
			Specified Locations 
		********************************/	
		SELECT 	substring(el.employerKey,3,3) as Division,
				p.SSN,
				p.LastName as [Last Name], 
				p.firstName as [First Name],
				p.middleName as [Middle Name],
				convert(varchar,pc.coverageChangeDate,101) as [Coverage Change Date],
				pd.productName as Product,
				o.optionName as [Option],
				ISNULL(ocl.coverageName,'') as [Coverage Level],
				CASE p.eePersonStatusID
					WHEN 17 THEN CASE WHEN PD.EmployerKey IN ('6','14','16','17','13','7') THEN 0.00
							ELSE pc.monthlyPremium
							END
					ELSE CASE WHEN PD.EmployerKey IN ('19','20') THEN PC.MonthlyCostPre
						ELSE pc.monthlyPremium
						END
					END	as [Monthly Premium],
				pc.Volume
		FROM 	EmployersLocation el 
				inner join persons p on el.employersLocationID=p.employersLocationID
				inner join payCycle cyc on p.PayCycleID = cyc.PayCycleID
				inner join personCoverage pc on p.personsID=pc.personsID
				inner join Employers e on el.employersID=e.employersID
				inner join Products pd on pc.productsID=pd.productsID
				inner join Options o on pc.optionsID=o.optionsID
				left join OptionsCoverageLevels ocl on pc.eeCoverageLevelsID=ocl.eeCoverageLevelsID
													and pc.optionsID=ocl.optionsID
		WHERE 	e.employerKey=@varEmployersID 
		and 	substring(el.employerKey,3,3) = @varLocationCode 
		AND		PC.CoverageBeginDate != ISNULL(PC.CoverageEndDate,DATEADD(day,1,PC.CoverageBeginDate))
		AND		pc.CoverageBeginDate <= @dte15thDate
		AND		(
					PC.CoverageEndDate IS NULL
				OR	PC.CoverageEndDate >= @dte15thDate
				)
		and 	o.optOutFlag != 1 
		and 	o.carriersID != 39
		ORDER BY 
				p.lastName, 
				p.firstName, 
				p.SSN, 
				pd.productName

	END


/* Print 5 Blank Lines - we will do since FileCreator will print a Header also */
SELECT	TOP 2 ''
FROM	sysobjects --using sysobjects here since the name will not change and there will be more than 4 records here

/* Do the Totals */
CREATE TABLE #tmpTotals
	(
	ProcessOrder		int,
	Division			varchar(30),
	Product				varchar(100),
	[Option]			varchar(100),
	Lives				int,
	[Monthly Premium]	decimal(18,2),
	Volume				decimal(18,2)
	)

IF	@varLocationCode IS NULL
	BEGIN
	
		INSERT INTO #tmpTotals
		SELECT 	1 as ProcessOrder,
				substring(el.employerKey,3,3) as Division,
				pd.productName as Product,
				o.optionName as [Option], 
				count(pc.personsID) as Lives,
				sum(CASE p.eePersonStatusID
					WHEN 17 THEN CASE WHEN PD.EmployerKey IN ('6','14','16','17','13','7') THEN 0.00
							ELSE pc.monthlyPremium
							END
					ELSE CASE WHEN PD.EmployerKey IN ('19','20') THEN PC.MonthlyCostPre
						ELSE pc.monthlyPremium
						END
					END)	as [Monthly Premium],
				sum(pc.Volume) as Volume
		FROM 	EmployersLocation el 
				inner join persons p on el.employersLocationID=p.employersLocationID
				inner join payCycle cyc on p.PayCycleID = cyc.PayCycleID
				inner join personCoverage pc on p.personsID=pc.personsID
				inner join Employers e on el.employersID=e.employersID
				inner join Products pd on pc.productsID=pd.productsID
				inner join Options o on pc.optionsID=o.optionsID
				left join OptionsCoverageLevels ocl on pc.eeCoverageLevelsID=ocl.eeCoverageLevelsID
					and pc.optionsID=ocl.optionsID
		WHERE 	e.employerKey=@varEmployersID 
		AND		PC.CoverageBeginDate != ISNULL(PC.CoverageEndDate,DATEADD(day,1,PC.CoverageBeginDate))
		AND		pc.CoverageBeginDate <= @dte15thDate
		AND		(
					PC.CoverageEndDate IS NULL
				OR	PC.CoverageEndDate >= @dte15thDate
				)
		and 	o.optOutFlag != 1 
		and 	o.carriersID != 39
		GROUP BY 
				substring(el.employerKey,3,3),
				pd.productName,
				o.optionName 
				

		INSERT INTO #tmpTotals
		SELECT	2 as ProcessOrder,
				'Grand Total',
				'',
				'',
				count(pc.personsID) as Lives,
				sum(CASE p.eePersonStatusID
					WHEN 17 THEN CASE WHEN PD.EmployerKey IN ('6','14','16','17','13','7') THEN 0.00
							ELSE pc.monthlyPremium
							END
					ELSE CASE WHEN PD.EmployerKey IN ('19','20') THEN PC.MonthlyCostPre
						ELSE pc.monthlyPremium
						END
					END)	as [Monthly Premium],
				sum(pc.Volume) as Volume
		FROM 	EmployersLocation el 
				inner join persons p on el.employersLocationID=p.employersLocationID
				inner join payCycle cyc on p.PayCycleID = cyc.PayCycleID
				inner join personCoverage pc on p.personsID=pc.personsID
				inner join Employers e on el.employersID=e.employersID
				inner join Products pd on pc.productsID=pd.productsID
				inner join Options o on pc.optionsID=o.optionsID
				left join OptionsCoverageLevels ocl on pc.eeCoverageLevelsID=ocl.eeCoverageLevelsID
					and pc.optionsID=ocl.optionsID
		WHERE 	e.employerKey=@varEmployersID
		AND		PC.CoverageBeginDate != ISNULL(PC.CoverageEndDate,DATEADD(day,1,PC.CoverageBeginDate))
		AND		pc.CoverageBeginDate <= @dte15thDate
		AND		(
					PC.CoverageEndDate IS NULL
				OR	PC.CoverageEndDate >= @dte15thDate
				)
		and 	o.optOutFlag != 1 
		and 	o.carriersID != 39

		/**************************
			Print the Results
		**************************/
		SELECT	Division,
				Product,
				[Option],
				Lives,
				[Monthly Premium],
				Volume
		FROM	#tmpTotals
		ORDER BY
				ProcessOrder,
				Product,
				Division,
				[Option]
				
		/*Clear the Results */
		DELETE
		FROM	#tmpTotals
		
		
		
		/* Just Product / Option */
		INSERT INTO #tmpTotals
		SELECT 	1 as ProcessOrder,
				'' as Division,
				pd.productName as Product,
				o.optionName as [Option], 
				count(pc.personsID) as Lives,
				sum(CASE p.eePersonStatusID
					WHEN 17 THEN CASE WHEN PD.EmployerKey IN ('6','14','16','17','13','7') THEN 0.00
							ELSE pc.monthlyPremium
							END
					ELSE CASE WHEN PD.EmployerKey IN ('19','20') THEN PC.MonthlyCostPre
						ELSE pc.monthlyPremium
						END
					END)	as [Monthly Premium],
				sum(pc.Volume) as Volume
		FROM 	EmployersLocation el 
				inner join persons p on el.employersLocationID=p.employersLocationID
				inner join payCycle cyc on p.PayCycleID = cyc.PayCycleID
				inner join personCoverage pc on p.personsID=pc.personsID
				inner join Employers e on el.employersID=e.employersID
				inner join Products pd on pc.productsID=pd.productsID
				inner join Options o on pc.optionsID=o.optionsID
				left join OptionsCoverageLevels ocl on pc.eeCoverageLevelsID=ocl.eeCoverageLevelsID
					and pc.optionsID=ocl.optionsID
		WHERE 	e.employerKey=@varEmployersID 
		AND		PC.CoverageBeginDate != ISNULL(PC.CoverageEndDate,DATEADD(day,1,PC.CoverageBeginDate))
		AND		pc.CoverageBeginDate <= @dte15thDate
		AND		(
					PC.CoverageEndDate IS NULL
				OR	PC.CoverageEndDate >= @dte15thDate
				)
		and 	o.optOutFlag != 1 
		and 	o.carriersID != 39
		GROUP BY 
				pd.productName,
				o.optionName 
				

		INSERT INTO #tmpTotals
		SELECT	2 as ProcessOrder,
				'Grand Total',
				'',
				'',
				count(pc.personsID) as Lives,
				sum(CASE p.eePersonStatusID
					WHEN 17 THEN CASE WHEN PD.EmployerKey IN ('6','14','16','17','13','7') THEN 0.00
							ELSE pc.monthlyPremium
							END
					ELSE CASE WHEN PD.EmployerKey IN ('19','20') THEN PC.MonthlyCostPre
						ELSE pc.monthlyPremium
						END
					END)	as [Monthly Premium],
				sum(pc.Volume) as Volume
		FROM 	EmployersLocation el 
				inner join persons p on el.employersLocationID=p.employersLocationID
				inner join payCycle cyc on p.PayCycleID = cyc.PayCycleID
				inner join personCoverage pc on p.personsID=pc.personsID
				inner join Employers e on el.employersID=e.employersID
				inner join Products pd on pc.productsID=pd.productsID
				inner join Options o on pc.optionsID=o.optionsID
				left join OptionsCoverageLevels ocl on pc.eeCoverageLevelsID=ocl.eeCoverageLevelsID
					and pc.optionsID=ocl.optionsID
		WHERE 	e.employerKey=@varEmployersID
		AND		PC.CoverageBeginDate != ISNULL(PC.CoverageEndDate,DATEADD(day,1,PC.CoverageBeginDate))
		AND		pc.CoverageBeginDate <= @dte15thDate
		AND		(
					PC.CoverageEndDate IS NULL
				OR	PC.CoverageEndDate >= @dte15thDate
				)
		and 	o.optOutFlag != 1 
		and 	o.carriersID != 39

		/**************************
			Print the Results
		**************************/
		SELECT	Division,
				Product,
				[Option],
				Lives,
				[Monthly Premium],
				Volume
		FROM	#tmpTotals
		ORDER BY
				ProcessOrder,
				Product,
				[Option]
				
				
		/*Clear the Results */
		DELETE
		FROM	#tmpTotals

		INSERT INTO #tmpTotals
		SELECT 	1 as ProcessOrder,
				substring(el.employerKey,3,3) as Division,
				'' as Product,
				'' as [Option], 
				count(pc.personsID) as Lives,
				sum(CASE p.eePersonStatusID
					WHEN 17 THEN CASE WHEN PD.EmployerKey IN ('6','14','16','17','13','7') THEN 0.00
							ELSE pc.monthlyPremium
							END
					ELSE CASE WHEN PD.EmployerKey IN ('19','20') THEN PC.MonthlyCostPre
						ELSE pc.monthlyPremium
						END
					END)	as [Monthly Premium],
				sum(pc.Volume) as Volume
		FROM 	EmployersLocation el 
				inner join persons p on el.employersLocationID=p.employersLocationID
				inner join payCycle cyc on p.PayCycleID = cyc.PayCycleID
				inner join personCoverage pc on p.personsID=pc.personsID
				inner join Employers e on el.employersID=e.employersID
				inner join Products pd on pc.productsID=pd.productsID
				inner join Options o on pc.optionsID=o.optionsID
				left join OptionsCoverageLevels ocl on pc.eeCoverageLevelsID=ocl.eeCoverageLevelsID
					and pc.optionsID=ocl.optionsID
		WHERE 	e.employerKey=@varEmployersID 
		AND		PC.CoverageBeginDate != ISNULL(PC.CoverageEndDate,DATEADD(day,1,PC.CoverageBeginDate))
		AND		pc.CoverageBeginDate <= @dte15thDate
		AND		(
					PC.CoverageEndDate IS NULL
				OR	PC.CoverageEndDate >= @dte15thDate
				)
		and 	o.optOutFlag != 1 
		and 	o.carriersID != 39
		GROUP BY 
				substring(el.employerKey,3,3)				

		INSERT INTO #tmpTotals
		SELECT	2 as ProcessOrder,
				'Grand Total',
				'',
				'',
				count(pc.personsID) as Lives,
				sum(CASE p.eePersonStatusID
					WHEN 17 THEN CASE WHEN PD.EmployerKey IN ('6','14','16','17','13','7') THEN 0.00
							ELSE pc.monthlyPremium
							END
					ELSE CASE WHEN PD.EmployerKey IN ('19','20') THEN PC.MonthlyCostPre
						ELSE pc.monthlyPremium
						END
					END)	as [Monthly Premium],
				sum(pc.Volume) as Volume
		FROM 	EmployersLocation el 
				inner join persons p on el.employersLocationID=p.employersLocationID
				inner join payCycle cyc on p.PayCycleID = cyc.PayCycleID
				inner join personCoverage pc on p.personsID=pc.personsID
				inner join Employers e on el.employersID=e.employersID
				inner join Products pd on pc.productsID=pd.productsID
				inner join Options o on pc.optionsID=o.optionsID
				left join OptionsCoverageLevels ocl on pc.eeCoverageLevelsID=ocl.eeCoverageLevelsID
					and pc.optionsID=ocl.optionsID
		WHERE 	e.employerKey=@varEmployersID
		AND		PC.CoverageBeginDate != ISNULL(PC.CoverageEndDate,DATEADD(day,1,PC.CoverageBeginDate))
		AND		pc.CoverageBeginDate <= @dte15thDate
		AND		(
					PC.CoverageEndDate IS NULL
				OR	PC.CoverageEndDate >= @dte15thDate
				)
		and 	o.optOutFlag != 1 
		and 	o.carriersID != 39

		/**************************
			Print the Results
		**************************/
		SELECT	Division,
				Product,
				[Option],
				Lives,
				[Monthly Premium],
				Volume
		FROM	#tmpTotals
		ORDER BY
				ProcessOrder,
				Division
				
		/*Clear the Results */
		DELETE
		FROM	#tmpTotals
		
	END
ELSE
	BEGIN
	
		INSERT INTO #tmpTotals
		SELECT 	1 as ProcessOrder,
				substring(el.employerKey,3,3) as Division,
				pd.productName as Product,
				o.optionName as [Option], 
				count(pc.personsID) as Lives,
				sum(CASE p.eePersonStatusID
					WHEN 17 THEN CASE WHEN PD.EmployerKey IN ('6','14','16','17','13','7') THEN 0.00
							ELSE pc.monthlyPremium
							END
					ELSE CASE WHEN PD.EmployerKey IN ('19','20') THEN PC.MonthlyCostPre
						ELSE pc.monthlyPremium
						END
					END)	as [Monthly Premium],
				sum(pc.Volume) as Volume
		FROM 	EmployersLocation el 
				inner join persons p on el.employersLocationID=p.employersLocationID
				inner join payCycle cyc on p.PayCycleID = cyc.PayCycleID
				inner join personCoverage pc on p.personsID=pc.personsID
				inner join Employers e on el.employersID=e.employersID
				inner join Products pd on pc.productsID=pd.productsID
				inner join Options o on pc.optionsID=o.optionsID
				left join OptionsCoverageLevels ocl on pc.eeCoverageLevelsID=ocl.eeCoverageLevelsID
					and pc.optionsID=ocl.optionsID
		WHERE 	e.employerKey=@varEmployersID
		and 	substring(el.employerKey,3,3) = @varLocationCode
		AND		PC.CoverageBeginDate != ISNULL(PC.CoverageEndDate,DATEADD(day,1,PC.CoverageBeginDate))
		AND		pc.CoverageBeginDate <= @dte15thDate
		AND		(
					PC.CoverageEndDate IS NULL
				OR	PC.CoverageEndDate >= @dte15thDate
				)
		and 	o.optOutFlag != 1 
		and 	o.carriersID != 39
		GROUP BY 
				substring(el.employerKey,3,3),
				pd.productName,
				o.optionName 
				
				
		INSERT INTO #tmpTotals
		SELECT 	2 as ProcessOrder,
				'Grand Total',
				'',
				'',
				count(pc.personsID) as Lives,
				sum(CASE p.eePersonStatusID
					WHEN 17 THEN CASE WHEN PD.EmployerKey IN ('6','14','16','17','13','7') THEN 0.00
							ELSE pc.monthlyPremium
							END
					ELSE CASE WHEN PD.EmployerKey IN ('19','20') THEN PC.MonthlyCostPre
						ELSE pc.monthlyPremium
						END
					END)	as [Monthly Premium],
				sum(pc.Volume) as Volume
		FROM 	EmployersLocation el 
				inner join persons p on el.employersLocationID=p.employersLocationID
				inner join payCycle cyc on p.PayCycleID = cyc.PayCycleID
				inner join personCoverage pc on p.personsID=pc.personsID
				inner join Employers e on el.employersID=e.employersID
				inner join Products pd on pc.productsID=pd.productsID
				inner join Options o on pc.optionsID=o.optionsID
				left join OptionsCoverageLevels ocl on pc.eeCoverageLevelsID=ocl.eeCoverageLevelsID
					and pc.optionsID=ocl.optionsID
		WHERE 	e.employerKey=@varEmployersID
		and 	substring(el.employerKey,3,3) = @varLocationCode
		AND		PC.CoverageBeginDate != ISNULL(PC.CoverageEndDate,DATEADD(day,1,PC.CoverageBeginDate))
		AND		pc.CoverageBeginDate <= @dte15thDate
		AND		(
					PC.CoverageEndDate IS NULL
				OR	PC.CoverageEndDate >= @dte15thDate
				)
		and 	o.optOutFlag != 1 
		and 	o.carriersID != 39

		/**************************
			Print the Results
		**************************/
		SELECT	Division,
				Product,
				[Option],
				Lives,
				[Monthly Premium],
				Volume
		FROM	#tmpTotals
		ORDER BY
				ProcessOrder,
				Product,
				Division,
				[Option]
				
	END




DROP TABLE #tmpTotals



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
			WHEN 1 THEN 'Error There was a Problem Truncating the BAFF Tables'
			WHEN 2 THEN 'Error There was a Problem Deleting the specified Employer in the BAFF Tables'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

GO


GRANT EXECUTE ON [dbo].[map_FC_GetHolmanE01] TO [eeCampus]
GO
GRANT EXECUTE ON [dbo].[map_FC_GetHolmanE01]  TO [eeMapper] 
GO 
GRANT EXECUTE ON [dbo].[map_FC_GetHolmanE01]  TO [PROVCO\ETCHADevelopment] 
GO 
GRANT EXECUTE ON [dbo].[map_FC_GetHolmanE01]  TO [UP\C3B2A1DEVUA] 
GO 
GRANT EXECUTE ON [dbo].[map_FC_GetHolmanE01]  TO [UP\C3B2A1PRD]
GO
