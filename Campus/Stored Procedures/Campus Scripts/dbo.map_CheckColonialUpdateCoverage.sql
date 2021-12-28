   
if exists (select * from sysobjects where id = object_id(N'[dbo].[map_CheckColonialUpdateCoverage]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[map_CheckColonialUpdateCoverage]
GO




CREATE PROCEDURE dbo.map_CheckColonialUpdateCoverage
								(
								@intTestMode				as int,
								@intGroupEmployerID 		as int, 
								@varSSN						as char(11),
								@varProductsID				as varchar(5),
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
								@intPersonsID				as int 				OUTPUT, --This is for the Change Log
								@varBeforeValue				as varchar(1000)	OUTPUT,
								@varAfterValue				as varchar(1000) 	OUTPUT
								)


AS


/******************************************************************
Purpose :	This Proc will 

Inputs  :   @intGroupEmployerID 	as int, 
			@varSSN					as char(11),
			@varProductsID			as varchar(5),
			@dteCoverageBeginDate	as smalldatetime,
			@dteCoverageChangeDate 	as smalldatetime,
			@dteCoverageEndDate		as smalldatetime,
			@decGoalAmount			as decimal(18,2),
			@decMonthlyCostPre		as decimal(18,2),
			@decMonthlyCostPost		as decimal(18,2),
			@decMonthlyPremium		as decimal(18,2),
			@decVolume				as decimal(18,2),
			@intTaxFlag				as int,
			@varBillingCode			as varchar(50)
								
		
Returns :   1 - SU 		- Record was Sync'd - Update Required
			2 - SN 		- Record was Sync'd - No Action Required
			3 - SIMC 	- SSN was in Multiple Companies with different BCN
			4 - NPROD 	- No Product for the selcted Employee
			5 - NOSSN	- No SSN in Campus for that Employer Group
			6 - OOO		- Current Option is Opt Out, and there is more than 1 Non-OptOut Option
			7 - DPBCN	- The SSN is duplicated with the Same product, and BCN


Authors	:	Christopher Richards		6/20/2003

History:	

Notes:		

Sample:


*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)
DECLARE @decPayPeriodCostPre	decimal(18,2)
DECLARE	@decPayPeriodCostPost	decimal(18,2)

DECLARE	@intNumberOfRecords		int
DECLARE	@intNumberOfRecords2	int
DECLARE	@intPersonsCoverageID	int
DECLARE	@intReturn				int

--Query on SSN, ProductsID
SELECT	@intNumberOfRecords = Count(PC.PersonsID)
FROM	Persons P
		INNER JOIN Employers E ON P.EmployersID = E.EmployersID
		INNER JOIN PersonCoverage PC ON P.PersonsID = PC.PersonsID
		INNER JOIN Products PROD ON PC.ProductsID = PROD.ProductsID
WHERE	E.GroupEmployerID = @intGroupEmployerID
AND		P.SSN = @varSSN
AND		PROD.EmployerKey = @varProductsID

IF	@intNumberOfRecords = 1
	BEGIN
		--There is 1 record that got returned and we will update this record with the values passed in
		SELECT	@intPersonsID			= PC.PersonsID,
				@intPersonsCoverageID 	= PC.PersonsCoverageID
		FROM	Persons P
				INNER JOIN Employers E ON P.EmployersID = E.EmployersID
				INNER JOIN PersonCoverage PC ON P.PersonsID = PC.PersonsID
				INNER JOIN Products PROD ON PC.ProductsID = PROD.ProductsID
		WHERE	E.GroupEmployerID = @intGroupEmployerID
		AND		P.SSN = @varSSN
		AND		PROD.EmployerKey = @varProductsID
		
		-- Call the proc to Update the Values
		EXEC @intReturn = map_UpdateColonialCoverage	@intTestMode,
														@dteCoverageBeginDate, 
														@dteCoverageChangeDate, 
														@dteCoverageEndDate, 
														@dteCoverageCostChangeDate,
														@decMonthlyCostPre, 
														@decMonthlyCostPost, 
														@decMonthlyPremium, 
														@decVolume, 
														@intTaxFlag, 
														@varBillingCode, 
														@intPersonsID, 
														@intPersonsCoverageID, 
														@varBeforeValue OUTPUT , 
														@varAfterValue OUTPUT 
														
		RETURN @intReturn

	END
ELSE
	BEGIN
	
		IF @intNumberOfRecords > 1
			BEGIN
				--Return > 1 Record
				--Query on SSN, ProductsID, BCN
				SELECT	@intNumberOfRecords2 = Count(PC.PersonsID)
				FROM	Persons P
						INNER JOIN Employers E ON P.EmployersID = E.EmployersID
						INNER JOIN PersonCoverage PC ON P.PersonsID = PC.PersonsID
						INNER JOIN Products PROD ON PC.ProductsID = PROD.ProductsID
				WHERE	E.GroupEmployerID = @intGroupEmployerID
				AND		P.SSN = @varSSN
				AND		PROD.EmployerKey = @varProductsID
				AND		PC.BillingCode = @varBillingCode
				
				IF	@intNumberOfRecords2 = 1
					BEGIN
						--IF = 1 Record
						SELECT	@intPersonsID			= PC.PersonsID,
								@intPersonsCoverageID 	= PC.PersonsCoverageID
						FROM	Persons P
								INNER JOIN Employers E ON P.EmployersID = E.EmployersID
								INNER JOIN PersonCoverage PC ON P.PersonsID = PC.PersonsID
								INNER JOIN Products PROD ON PC.ProductsID = PROD.ProductsID
						WHERE	E.GroupEmployerID = @intGroupEmployerID
						AND		P.SSN = @varSSN
						AND		PROD.EmployerKey = @varProductsID
						AND		PC.BillingCode = @varBillingCode

						-- Call the proc to Update the Values
						EXEC @intReturn = map_UpdateColonialCoverage	@intTestMode,
																		@dteCoverageBeginDate, 
																		@dteCoverageChangeDate, 
																		@dteCoverageEndDate, 
																		@dteCoverageCostChangeDate,
																		@decMonthlyCostPre, 
																		@decMonthlyCostPost, 
																		@decMonthlyPremium, 
																		@decVolume, 
																		@intTaxFlag, 
																		@varBillingCode, 
																		@intPersonsID, 
																		@intPersonsCoverageID, 
																		@varBeforeValue OUTPUT , 
																		@varAfterValue OUTPUT 

						RETURN @intReturn

					END
				ELSE
					BEGIN
						IF @intNumberOfRecords2 = 0
							BEGIN
								--Return 3 - SIMC 	- SSN was in Multiple Companies with different BCN
								RETURN 3
							END
						ELSE
							BEGIN
								--Return 7 - DPBCN	- The SSN is duplicated with the Same product, and BCN
								RETURN 7
							END
					END
			END
		ELSE
			BEGIN
				--There were no records that match on SSN and ProductsID
				IF @intNumberOfRecords = 0
					BEGIN
						--See if the SSN Exists in Campus
						SELECT	@intNumberOfRecords2 = Count(P.PersonsID)
						FROM	Persons P
								INNER JOIN Employers E ON P.EmployersID = E.EmployersID
						WHERE	E.GroupEmployerID = @intGroupEmployerID
						AND		P.SSN = @varSSN
						
						IF	@intNumberOfRecords2 = 0
							BEGIN
								--Return 5 - NOSSN = No SSN in Campus
								RETURN 5
							END
						ELSE
							BEGIN
								--Return 4 - NPROD - No Product for specified SSN in Campus
								RETURN 4
							END
					END
			END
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
			WHEN 1 THEN 'Error There was a Problem Truncating the BAFF Tables'
			WHEN 2 THEN 'Error There was a Problem Deleting the specified Employer in the BAFF Tables'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN


GO

GRANT  EXECUTE  ON [dbo].[map_CheckColonialUpdateCoverage]  TO [eemapper]
GRANT  EXECUTE  ON [dbo].[map_CheckColonialUpdateCoverage]  TO [eecampus]

GO
