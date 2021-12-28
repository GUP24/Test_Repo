   
if exists (select * from sysobjects where id = object_id(N'[dbo].[map_UpdateColonialCoverage]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[map_UpdateColonialCoverage]
GO



CREATE PROCEDURE [dbo].[map_UpdateColonialCoverage]
								(
								@intTestMode				as int,
								@dteCoverageBeginDate		as smalldatetime,
								@dteCoverageChangeDate 		as smalldatetime,
								@dteCoverageEndDate			as smalldatetime,
								@dteCoverageCostChangeDate	as smalldatetime,
								@decMonthlyCostPre			as decimal(18,2),
								@decMonthlyCostPost			as decimal(18,2),
								@decMonthlyPremium			as decimal(18,2),
								@decVolume					as decimal(18,2),
								@intTaxFlag					as int,
								@varBillingCode				as varchar(50),
								@intPersonsID				as int,
								@intPersonsCoverageID		as int,				--This is PersonsID and an output var on the other sp
								@varBeforeValue				as varchar(1000)	OUTPUT,
								@varAfterValue				as varchar(1000) 	OUTPUT
								)


AS


/******************************************************************
Purpose :	This Proc will Update the coverage record for Colonial Update

Inputs  :   @dteCoverageBeginDate	as smalldatetime,
			@dteCoverageChangeDate 	as smalldatetime,
			@dteCoverageEndDate		as smalldatetime,
			@decGoalAmount			as decimal(18,2),
			@decMonthlyCostPre		as decimal(18,2),
			@decMonthlyCostPost		as decimal(18,2),
			@decMonthlyPremium		as decimal(18,2),
			@decVolume				as decimal(18,2),
			@intTaxFlag				as int,
			@varBillingCode			as varchar(50),
			
								
		
Returns :   1 - SU 		- Record was Sync'd - Update Required
			2 - SN 		- Record was Sync'd - No Action Required
			3 - SIMC 	- SSN was in Multiple Companies with different BCN
			4 - NPROD 	- No Product for the selcted Employee
			5 - NOSSN	- No SSN in Campus for that Employer Group
			6 - OOO		- Current Option is Opt Out, and there is more than 1 Non-OptOut Option
			7 - DPBCN	- The SSN is duplicated with the Same product, and BCN


Authors	:	Christopher Richards		6/20/2003

			Thuy Bui					05/27/2004		Modified
														Do not update Tax Flag value

History:	

Notes:		

Sample:


*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)
DECLARE @decPayPeriodCostPre	decimal(18,2)
DECLARE	@decPayPeriodCostPost	decimal(18,2)

DECLARE	@dteCampusCoverageCostChangeDate	smalldatetime	--If the Cost Change
DECLARE	@dteCampusCoverageChangeDate		smalldatetime	--If the Cost Changes in Campus - we will use the CoverageChangeDate on the file
DECLARE	@dteCarrierStartDate		smalldatetime	--If the Option Changes
DECLARE	@dteAssignmentDate			smalldatetime	--If the Option Changes
DECLARE	@dteCampusCoverageEnddate	smalldatetime	

DECLARE	@intProductsID			int
DECLARE	@intOptionsID			int
DECLARE	@intNumberOfPayChecks	int

DECLARE	@intCount				int
DECLARE	@intRequireUpdate		int
DECLARE	@intAddOptOut			int
DECLARE	@intUpdOptOut			int
DECLARE	@intOptOutOptionsID		int

DECLARE @intPersonStatusID		int


/*************************
Check to see if this person has Terminated in Campus
--If they have Termd, we don't update this person
	--We will return that as "2" or Already Syncd
**************************/
SELECT	@intPersonStatusID = eePersonStatusID
FROM	Persons
WHERE	PersonsID = @intPersonsID

IF 		@intPersonStatusID IS NOT NULL AND @intPErsonStatusID IN (1,6,13,15,16)
		RETURN 2	--Return that everything has been syncd

/*************************
--Populate the Default Values and Make the update...capture the before and after values
*************************/
SELECT	@intRequireUpdate 					= 0,	--Set Default for Flag
		@intAddOptOut						= 0,	--Set Default for Flag
		@intUpdOptOut						= 0,	--Set Default for Flag
		@intProductsID						= ProductsID,
		@intOptionsID 						= OptionsID,
		@dteCampusCoverageEndDate			= CoverageEndDate,
		@dteCampusCoverageCostChangeDate	= CoverageCostChangeDate,
		@dteCampusCoverageChangeDate		= CoverageChangeDate,
		@dteCarrierStartDate				= CarrierStartDate,
		@dteAssignmentDate					= AssignmentDate,
		@varBeforeValue = 	ISNULL(CAST(CONVERT(varchar,CoverageBeginDate,101) as varchar),'') + '|' + 
							ISNULL(CAST(CONVERT(varchar,CoverageChangeDate,101) as varchar),'')	+ '|' + 
							ISNULL(CAST(CONVERT(varchar,CoverageEndDate,101) as varchar),'')	+ '|' + 
							ISNULL(CAST(MonthlyCostPre as varchar),'')	+ '|' + 
							ISNULL(CAST(MonthlyCostPost as varchar),'')	+ '|' + 
							ISNULL(CAST(MonthlyPremium as varchar),'')	+ '|' + 
							ISNULL(CAST(Volume as varchar),'')	+ '|' + 
							ISNULL(CAST(TaxFlag as varchar),'') + '|' + 
							ISNULL(CAST(BillingCode as varchar),'')	+ '|' + 
							ISNULL(CAST(CONVERT(varchar,CoverageCostChangeDate,101) as varchar),''),
		@varAfterValue =	ISNULL(CAST(CONVERT(varchar,@dteCoverageBeginDate,101) as varchar),'')	+ '|' + 
							ISNULL(CAST(CONVERT(varchar,@dteCoverageChangeDate,101) as varchar),'')	+ '|' + 
							ISNULL(CAST(CONVERT(varchar,@dteCoverageEndDate,101) as varchar),'')	+ '|' + 
							ISNULL(CAST(@decMonthlyCostPre as varchar),'')	+ '|' + 
							ISNULL(CAST(@decMonthlyCostPost as varchar),'')	+ '|' + 
							ISNULL(CAST(@decMonthlyPremium as varchar),'')	+ '|' + 
							ISNULL(CAST(@decVolume as varchar),'')	+ '|' + 
							ISNULL(CAST(@intTaxFlag as varchar),'')	+ '|' + 
							ISNULL(CAST(@varBillingCode as varchar),'') + '|'
FROM	PersonCoverage PC
WHERE	PersonsCoverageID = @intPersonsCoverageID

--If we are running in TestMode, don't return before / after values
/*
IF	@intTestMode = 1
	BEGIN
		SET @varBeforeValue = ''
		SET	@varAfterValue = ''
	END
*/

/********************
Validate CoverageEndDate
********************/
EXEC map_ColonialValidateCovEndDate	@intPersonsID, 
									@intPersonsCoverageID, 
									@intProductsID, 
									@dteCoverageEndDate, 
									@intRequireUpdate OUTPUT , 
									@intAddOptOut OUTPUT , 
									@intUpdOptOut OUTPUT 

--select	@intRequireUpdate, @intAddOptOut, @intUpdOptOut

/**************
Validate that the Option is not Opt Out
**************/
IF	@intUpdOptOut = 1
	BEGIN
		
		--Get the Opt Out OptionID since they should be Opt Out in Campus
		SELECT	@intOptionsID = OptionsID
		FROM	Options
		WHERE	ProductsID = @intProductsID
		AND		OptOutFlag = 1
	
		--Set the After Values to the to what we are loading for this person
		SELECT	@varAfterValue =	ISNULL(CAST(CONVERT(varchar,@dteCoverageEndDate,101) as varchar),'')	+ '|' + 
									ISNULL(CAST(CONVERT(varchar,@dteCoverageEndDate,101) as varchar),'')	+ '|' + 
									ISNULL(NULL,'')	+ '|' + 
									CAST(.00 as varchar)	+ '|' + 
									CAST(.00 as varchar)	+ '|' + 
									CAST(.00 as varchar)	+ '|' + 
									CAST(.00 as varchar)	+ '|' + 
--									CAST(1 as varchar)	+ '|' + 
									CAST(@intTaxFlag as varchar)	+ '|' + 
									ISNULL(CAST(@varBillingCode as varchar),'') + '|' +
									ISNULL(CAST(CONVERT(varchar,@dteCoverageEndDate,101) as varchar),'')

	END
ELSE
	BEGIN
	
		--Get the Active OptionID in Campus
		IF EXISTS (SELECT	*
					FROM	Options 
					WHERE	OptionsID = @intOptionsID
					AND		OptOutFlag = 1
					)
			BEGIN
				--The Option is OPT OUT
				--See if there if more than one Option that is not Opt Out
				SELECT	@intCount = Count(*)
				FROM	Options
				WHERE	ProductsID = @intProductsID
				AND		OptOutFlag = 0

				IF @intCount = 1
					BEGIN
						SELECT	@intOptionsID 						= OptionsID,
								@dteCampusCoverageChangeDate		= @dteCoverageChangeDate,
								@dteCampusCoverageCostChangeDate 	= @dteCoverageCostChangeDate,
								@dteCarrierStartDate 				= @dteCoverageBeginDate,
								@dteAssignmentDate 					= GETDATE()
						FROM	Options
						WHERE	ProductsID = @intProductsID
						AND		OptOutFlag = 0

						SET	@intRequireUpdate = 1
					END
				ELSE
					BEGIN
						SELECT	@varBeforeValue	= NULL,
								@varAfterValue 	= NULL

						--6 - OOO		- Current Option is Opt Out, and there is more than 1 Non-OptOut Option
						RETURN 6
					END

			END
	END


/***********
Check to see if the value has changed at all
***********/
IF	@intRequireUpdate = 0
	BEGIN
		IF	@intUpdOptOut = 1
			BEGIN

				IF EXISTS (SELECT	*
							FROM	PersonCoverage
							WHERE	PersonsCoverageID = @intPersonsCoverageID
							AND 	(
										OptionsID 							<> @intOptionsID
									OR	CoverageBeginDate					<> @dteCoverageEndDate
									OR	CoverageChangeDate					<> @dteCoverageEndDate
									OR	ISNULL(CoverageEndDate, '1/1/1900')	<> ISNULL(NULL,'1/1/1900')
									OR	MonthlyCostPre						<> .00
									OR	MonthlyCostPost						<> .00
									OR	Volume								<> .00
--									OR	TaxFlag								<> 1
									OR	ISNULL(BillingCode,'')				<> ISNULL(@varBillingCode,'')
									)
							)
					SET	@intRequireUpdate = 1
			END
		ELSE
			BEGIN
			
				IF EXISTS (SELECT	*
							FROM	PersonCoverage
							WHERE	PersonsCoverageID = @intPersonsCoverageID
							AND		(
										CoverageBeginDate 					<> @dteCoverageBeginDate
									OR	CoverageChangeDate 					<> @dteCoverageChangeDate
									OR	ISNULL(CoverageEndDate, '1/1/1900')	<> ISNULL(@dteCoverageEndDate,'1/1/1900')
									OR	MonthlyCostPre 						<> @decMonthlyCostPre
									OR	MonthlyCostPost 					<> @decMonthlyCostPost
									OR	MonthlyPremium 						<> @decMonthlyPremium
									OR	Volume 								<> @decVolume
--									OR 	TaxFlag 							<> @intTaxFlag
									OR	ISNULL(BillingCode,'') 				<> ISNULL(@varBillingCode,'')
									)
							)
					BEGIN

						---See if the Costs are changing - Update the Date in Campus
						IF EXISTS (SELECT	*
									FROM	PersonCoverage
									WHERE	PersonsCoverageID = @intPersonsCoverageID
									AND		(
												MonthlyCostPre 						<> @decMonthlyCostPre
											OR	MonthlyCostPost 					<> @decMonthlyCostPost
											OR	MonthlyPremium 						<> @decMonthlyPremium
											OR	Volume 								<> @decVolume
											)
									)
							BEGIN
								--Update the Cost Change Date if one of the Above Values Change
								SET @dteCampusCoverageCostChangeDate 	= @dteCoverageCostChangeDate
								SET	@dteCampusCoverageChangeDate		= @dteCoverageChangeDate
							END


						--If anything has changed - we flag it as requiring an update
						SET @intRequireUpdate = 1

					END
				ELSE
					BEGIN
						SELECT	@varBeforeValue = NULL,
								@varAfterValue = NULL

						--2 - SN 		- Record was Sync'd - No Action Required
						RETURN 2
					END
			END
	END

--Make sure we are not updating the value to Opt Out
--IF	@intUpdOptOut != 1
--	SET	@varAfterValue  = @varAfterValue  + ISNULL(CAST(CONVERT(varchar,@dteCampusCoverageCostChangeDate,101) as varchar),'')
							

/*************************
Update the Record
*************************/
IF	@intRequireUpdate = 1
	BEGIN

		--Update the Coverage Record with the informaiton that was passed in.
		IF	@intUpdOptOut = 1
			BEGIN

				SELECT	@varAfterValue =	ISNULL(CAST(CONVERT(varchar,@dteCoverageEndDate,101) as varchar),'')	+ '|' + 
											ISNULL(CAST(CONVERT(varchar,@dteCoverageEndDate,101) as varchar),'')	+ '|' + 
											ISNULL(NULL,'')	+ '|' + 
											CAST(.00 as varchar)	+ '|' + 
											CAST(.00 as varchar)	+ '|' + 
											CAST(.00 as varchar)	+ '|' + 
											CAST(.00 as varchar)	+ '|' + 
--											CAST(1 as varchar)	+ '|' + 
											CAST(@intTaxFlag as varchar)	+ '|' + 
											ISNULL(CAST(@varBillingCode as varchar),'') + '|' +
											ISNULL(CAST(CONVERT(varchar,@dteCoverageEndDate,101) as varchar),'')

				IF	@intTestMode = 0
					BEGIN
						--This Record Should be Opt Out
						UPDATE 	PC
						SET		OptionsID = @intOptionsID,
								CoverageBeginDate 		= @dteCoverageEndDate,
								CoverageChangeDate		= @dteCoverageEndDate,
								CoverageEndDate 		= NULL,
								CoverageCostChangeDate	= @dteCoverageEndDate,
								CarrierStartDate 		= @dteCoverageEndDate,
								AssignmentDate 			= GETDATE(),
								MonthlyCostPre 			= .00,
								PayPeriodCostPre		= .00,
								MonthlyCostPost 		= .00,
								PayPeriodCostPost		= .00,
								MonthlyPremium 			= .00,
								Volume 					= .00,
--								TaxFlag 				= 1,
								BillingCode				= @varBillingCode,
								eeElectionTypeID 		= 2,
								eeEventID   			= 35,
								EventDate 				= GETDATE(),
								ReasonID				= NULL,
								ReasonText				= NULL,
								AuditLogonID 			= -99
						FROM	PersonCoverage PC
						WHERE	PersonsCoverageID = @intPersonsCoverageID
					END
			END
		ELSE
			BEGIN

				--Get the number of PayChecks
				SELECT	@intNumberOfPaychecks = NbOfPayChecks
				FROM	Persons P
						INNER JOIN PayCycle CYC ON P.PayCycleID = CYC.PayCycleID
				WHERE	P.PersonsID = @intPersonsID

				SELECT	@varAfterValue =	ISNULL(CAST(CONVERT(varchar,@dteCoverageBeginDate,101) as varchar),'')	+ '|' + 
											ISNULL(CAST(CONVERT(varchar,@dteCampusCoverageChangeDate,101) as varchar),'')	+ '|' + 
											ISNULL(CAST(CONVERT(varchar,@dteCoverageEndDate,101) as varchar),'')	+ '|' + 
											ISNULL(CAST(@decMonthlyCostPre as varchar),'')	+ '|' + 
											ISNULL(CAST(@decMonthlyCostPost as varchar),'')	+ '|' + 
											ISNULL(CAST(@decMonthlyPremium as varchar),'')	+ '|' + 
											ISNULL(CAST(@decVolume as varchar),'')	+ '|' + 
											ISNULL(CAST(@intTaxFlag as varchar),'')	+ '|' + 
											ISNULL(CAST(@varBillingCode as varchar),'') + '|' +
											ISNULL(CAST(CONVERT(varchar,@dteCampusCoverageCostChangeDate,101) as varchar),'')

				IF	@intTestMode = 0
					BEGIN

						UPDATE 	PC
						SET		OptionsID = @intOptionsID,
								CoverageBeginDate 		= @dteCoverageBeginDate,
								CoverageChangeDate		= @dteCampusCoverageChangeDate,
								CoverageEndDate 		= @dteCoverageEndDate,
								CoverageCostChangeDate	= @dteCampusCoverageCostChangeDate,
								CarrierStartDate 		= @dteCarrierStartDate,
								AssignmentDate 			= @dteAssignmentDate,
								MonthlyCostPre 			= @decMonthlyCostPre,
								PayPeriodCostPre		= (@decMonthlyCostPre * 12) / @intNumberOfPayChecks,
								MonthlyCostPost 		= @decMonthlyCostPost,
								PayPeriodCostPost		= (@decMonthlyCostPost * 12) / @intNumberOfPayChecks,
								MonthlyPremium 			= @decMonthlyPremium,
								Volume 					= @decVolume,
--								TaxFlag 				= @intTaxFlag,
								BillingCode				= @varBillingCode,
								eeElectionTypeID 		= 2,
								eeEventID   			= 35,
								EventDate 				= GETDATE(),
								ReasonID				= NULL,
								ReasonText				= NULL,
								AuditLogonID 			= -99
						FROM	PersonCoverage PC
						WHERE	PersonsCoverageID = @intPersonsCoverageID
					END

			END
		--1 - SU 		- Record was Sync'd - Update Required
		EXEC map_ColonialAddOptOutRecord	@intTestMode,
											@intPersonsID, 
											@intPersonsCoverageID, 
											@intProductsID, 
											@dteCoverageEndDate, 
											@varBillingCode, 
											@intAddOptOut
		RETURN 1		
	
	END
ELSE
	BEGIN
		
		--Update was not required - lets check to see if we should add a record
		EXEC map_ColonialAddOptOutRecord	@intTestMode,
											@intPersonsID, 
											@intPersonsCoverageID, 
											@intProductsID, 
											@dteCoverageEndDate, 
											@varBillingCode, 
											@intAddOptOut
		
	END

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
			WHEN 1 THEN 'Error There was a Problem With the procedure'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

GO

GRANT  EXECUTE  ON [dbo].[map_UpdateColonialCoverage]  TO [eemapper]
GRANT  EXECUTE  ON [dbo].[map_UpdateColonialCoverage]  TO [eecampus]

GO

