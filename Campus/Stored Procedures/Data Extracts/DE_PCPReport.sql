/**************************************************************************************************
FOR:		PCP Report 
CAMPUS VERSION:	5.0 
DATE CREATED:	[07/01/2003] 
AUTHOR: 	[Paul Phillips]
DESCRIPTION:	Based on inputs for locationid the results may be presented for either a specific
		location or all employer's locations.  Also the report may present all employees
		enrolled in a benefit requiring a PCP or just employees that failed to specify a
		PCP or employees that specified a PCP.
MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
10/9/2003	P. Phillips	TTWEB # 5026.  Changed where clauses from (Opt.PCP1Flag = 1 or 
					       Opt.PCP2Flag = 1) to (Opt.PCP1Flag > 0 or 
					       Opt.PCP2Flag > 0).  This was preventing many Persons
					       from appearing on the report.

12/2/2003	P. Phillips	TTWEB # 5171   Changed DependentCoverage join to include DependentsID
					       from the Dependents table.  Also modified logic in where
					       clauses to combine PCPFlag checks with PCPName checks.

6/10/2009	Carlis		Converted to DE
___________________________________________________________________________________________________

***************************************************************************************************/

CREATE PROCEDURE stage.DE_PCPReport 
	@PCPReportType int, 
	@LocationID int, 
	@AdminID int, 
	@EmployersID int

AS

CREATE TABLE #Temp (
	DependentEmployee varchar(9),
	LocationName varchar(50),
	EmployerName varchar(50),
	EELastName varchar(50),
	EEFirstName varchar(50),
	DepLastName varchar(50),
	DepFirstName varchar(50),
	SSN varchar(11),
	Email varchar(50),
	HomePhone varchar(20),
	ProductName varchar(50),
	EffectiveDate smalldatetime,
	PCPName1 varchar(100),
	PCPName2 varchar (100),
	EstPCP1Patient tinyint,
	EstPCP2Patient tinyint,
	PCPReportType int)

DECLARE @ReportDate DateTime

SET @ReportDate = GETDATE()
IF @LocationID = 0
	Set @LocationID = NULL

IF @PCPReportType = 0 -- All Employees --
	BEGIN

		-- Current Benefits for Employee --
		INSERT INTO #Temp
		SELECT  Distinct 'Employee', EL.Name, ER.Name, P.LastName, P.FirstName, P.LastName,	P.FirstName, P.SSN, P.Email, P.HomePhone, Prod.ProductName, 
				PC.CoverageChangeDate, PC.PCPName1,	PC.PCPName2, PC.EstPCP1Patient,	PC.EstPCP2Patient,	@PCPReportType
		FROM    Employers ER
				INNER JOIN Persons P ON P.EmployersID = ER.EmployersID
				INNER JOIN EmpLocationAdmin EA ON EA.EmployersLocationID = P.EmployersLocationID
				INNER Join EmployersLocation EL ON EL.EmployersLocationID = EA.EmployersLocationID
				INNER Join PersonCoverage PC ON PC.PersonsID = P.PersonsID
				INNER Join Products Prod ON Prod.ProductsID = PC.ProductsID
				INNER Join Options Opt ON Opt.OptionsID = PC.OptionsID
		WHERE 	ER.EmployersID = @EmployersID
				AND EA.AdministrationID = @AdminID
				AND P.EmployersLocationID IN (Coalesce(@LocationID, P.EmployersLocationID))
				AND (P.TerminationDate > @ReportDate or P.TerminationDate IS NULL)
				AND P.SSN IS NOT NULL
				AND (PC.ProdOptCovTerminationDate > @ReportDate or PC.ProdOptCovTerminationDate Is NULL)
				AND (PC.CoverageEndDate > @ReportDate or PC.CoverageEndDate IS NULL)  
				AND (Opt.PCP1Flag > 0 OR Opt.PCP2Flag > 0)
				AND Opt.OptOutFlag = 0 

		-- New Benefits For Employee
		INSERT INTO #Temp
		SELECT  Distinct 'Employee', EL.Name, ER.Name, P.LastName, P.FirstName, P.LastName,	P.FirstName, P.SSN, P.Email, P.HomePhone, Prod.ProductName, 
				APC.CoverageChangeDate, APC.PCPName1,	APC.PCPName2, APC.EstPCP1Patient,	APC.EstPCP2Patient,	@PCPReportType
		FROM    Employers ER
				INNER JOIN Persons P ON P.EmployersID = ER.EmployersID
				INNER JOIN EmpLocationAdmin EA ON EA.EmployersLocationID = P.EmployersLocationID
				INNER Join EmployersLocation EL ON EL.EmployersLocationID = EA.EmployersLocationID
				INNER Join AppPersonCoverage APC ON APC.PersonsID = P.PersonsID
				INNER Join Products Prod ON PROD.ProductsID = APC.ProductsID
				INNER Join Options Opt ON Opt.OptionsID = APC.OptionsID
		WHERE	ER.EmployersID = @EmployersID
				AND EA.AdministrationID = @AdminID
				AND P.EmployersLocationID IN (Coalesce(@LocationID, P.EmployersLocationID))
				AND (P.TerminationDate > @ReportDate or P.TerminationDate IS NULL)
				AND P.SSN IS NOT NULL
				AND (APC.ProdOptCovTerminationDate > @ReportDate or APC.ProdOptCovTerminationDate Is NULL)
				AND (APC.CoverageEndDate > @ReportDate or APC.CoverageEndDate IS NULL)
				AND APC.eeApprovalFlagID = 1 
				AND (Opt.PCP1Flag > 0 OR Opt.PCP2Flag > 0)
				AND Opt.OptOutFlag = 0 

		-- Current Benefits For Dependent --
		INSERT INTO #Temp
		SELECT  Distinct 'Dependent', EL.Name, ER.Name, P.LastName, P.FirstName, D.LastName, D.FirstName, P.SSN, P.Email, P.HomePhone, Prod.ProductName, 
				PC.CoverageChangeDate, DC.PCPName1,	DC.PCPName2, DC.EstPCP1Patient,	DC.EstPCP2Patient,	@PCPReportType
		FROM    Employers ER
				INNER JOIN Persons P ON P.EmployersID = ER.EmployersID
				INNER JOIN Dependents D ON D.PersonsID = P.PersonsID
				INNER JOIN EmpLocationAdmin EA ON EA.EmployersLocationID = P.EmployersLocationID
				INNER Join EmployersLocation EL ON EL.EmployersLocationID = EA.EmployersLocationID
				INNER Join PersonCoverage PC ON PC.PersonsID = P.PersonsID
				INNER Join DependentCoverage DC ON DC.PersonsCoverageID = PC.PersonsCoverageID and D.DependentsID = DC.DependentsID
				INNER Join Products PROD ON PROD.ProductsID = PC.ProductsID
				INNER Join Options Opt ON Opt.OptionsID = PC.OptionsID
		WHERE	ER.EmployersID = @EmployersID
				AND EA.AdministrationID = @AdminID
				AND P.EmployersLocationID IN (Coalesce(@LocationID, P.EmployersLocationID))
				AND (P.TerminationDate > @ReportDate or P.TerminationDate IS NULL)
				AND P.SSN IS NOT NULL 
				AND (PC.ProdOptCovTerminationDate > @ReportDate or PC.ProdOptCovTerminationDate Is NULL)
				AND (Opt.PCP1Flag > 0 OR Opt.PCP2Flag > 0)
				AND Opt.OptOutFlag = 0 

		-- New Benefits For Dependent --
		INSERT INTO #Temp
		SELECT  Distinct 'Dependent', EL.Name, ER.Name, P.LastName, P.FirstName, D.LastName, D.FirstName, P.SSN, P.Email, P.HomePhone, Prod.ProductName, 
				ADC.CoverageChangeDate, ADC.PCPName1,	ADC.PCPName2, ADC.EstPCP1Patient,	ADC.EstPCP2Patient,	@PCPReportType
		FROM    Employers ER
				INNER JOIN Persons P ON P.EmployersID = ER.EmployersID
				INNER JOIN Dependents D ON D.PersonsID = P.PersonsID
				INNER JOIN EmpLocationAdmin EA ON EA.EmployersLocationID = P.EmployersLocationID
				INNER Join EmployersLocation EL ON EL.EmployersLocationID = EA.EmployersLocationID
				INNER Join AppPersonCoverage PC ON PC.PersonsID = P.PersonsID
				INNER Join AppDependentCoverage ADC ON ADC.PersonsCoverageID = PC.PersonsCoverageID and D.DependentsID = ADC.DependentsID
				INNER Join Products PROD ON PROD.ProductsID = PC.ProductsID
				INNER Join Options Opt ON Opt.OptionsID = PC.OptionsID
		WHERE	ER.EmployersID = @EmployersID
				AND EA.AdministrationID = @AdminID
				AND P.EmployersLocationID IN (Coalesce(@LocationID, P.EmployersLocationID))
				AND (P.TerminationDate > @ReportDate or P.TerminationDate IS NULL)
				AND P.SSN IS NOT NULL 
				AND (PC.ProdOptCovTerminationDate > @ReportDate or PC.ProdOptCovTerminationDate Is NULL)
				AND ADC.eeApprovalFlagID = 1
				AND (ADC.CoverageEndDate > @ReportDate or ADC.CoverageEndDate IS NULL)
				AND (Opt.PCP1Flag > 0 OR Opt.PCP2Flag > 0)
				AND Opt.OptOutFlag = 0 
	END

ELSE IF @PCPReportType = 1  -- Employees Missing a PCP --
	BEGIN 
		-- Current Benefits for Employee --
		INSERT INTO #Temp
		SELECT  Distinct 'Employee', EL.Name, ER.Name, P.LastName, P.FirstName, P.LastName,	P.FirstName, P.SSN, P.Email, P.HomePhone, Prod.ProductName, 
				PC.CoverageChangeDate, PC.PCPName1,	PC.PCPName2, PC.EstPCP1Patient,	PC.EstPCP2Patient,	@PCPReportType
		FROM    Employers ER
				INNER JOIN Persons P ON P.EmployersID = ER.EmployersID
				INNER JOIN EmpLocationAdmin EA ON EA.EmployersLocationID = P.EmployersLocationID
				INNER Join EmployersLocation EL ON EL.EmployersLocationID = EA.EmployersLocationID
				INNER Join PersonCoverage PC ON PC.PersonsID = P.PersonsID
				INNER Join Products Prod ON Prod.ProductsID = PC.ProductsID
				INNER Join Options Opt ON Opt.OptionsID = PC.OptionsID
		WHERE 	ER.EmployersID = @EmployersID
				AND EA.AdministrationID = @AdminID
				AND P.EmployersLocationID IN (Coalesce(@LocationID, P.EmployersLocationID))
				AND (P.TerminationDate > @ReportDate or P.TerminationDate IS NULL)
				AND P.SSN IS NOT NULL
				AND (PC.ProdOptCovTerminationDate > @ReportDate or PC.ProdOptCovTerminationDate Is NULL)
				AND (PC.CoverageEndDate > @ReportDate or PC.CoverageEndDate IS NULL)  
				AND Opt.OptOutFlag = 0 
				AND (((Opt.PCP1Flag > 0) AND (PC.PCPName1 IS NULL or PC.PCPName1 = '')) OR (Opt.PCP2Flag > 0 AND (PC.PCPName2 IS NULL or PC.PCPName2 = '')))

		-- New Benefits For Employee
		INSERT INTO #Temp
		SELECT  Distinct 'Employee', EL.Name, ER.Name, P.LastName, P.FirstName, P.LastName,	P.FirstName, P.SSN, P.Email, P.HomePhone, Prod.ProductName, 
				APC.CoverageChangeDate, APC.PCPName1,	APC.PCPName2, APC.EstPCP1Patient,	APC.EstPCP2Patient,	@PCPReportType
		FROM    Employers ER
				INNER JOIN Persons P ON P.EmployersID = ER.EmployersID
				INNER JOIN EmpLocationAdmin EA ON EA.EmployersLocationID = P.EmployersLocationID
				INNER Join EmployersLocation EL ON EL.EmployersLocationID = EA.EmployersLocationID
				INNER Join AppPersonCoverage APC ON APC.PersonsID = P.PersonsID
				INNER Join Products Prod ON PROD.ProductsID = APC.ProductsID
				INNER Join Options Opt ON Opt.OptionsID = APC.OptionsID
		WHERE	ER.EmployersID = @EmployersID
				AND EA.AdministrationID = @AdminID
				AND P.EmployersLocationID IN (Coalesce(@LocationID, P.EmployersLocationID))
				AND (P.TerminationDate > @ReportDate or P.TerminationDate IS NULL)
				AND P.SSN IS NOT NULL
				AND (APC.ProdOptCovTerminationDate > @ReportDate or APC.ProdOptCovTerminationDate Is NULL)
				AND (APC.CoverageEndDate > @ReportDate or APC.CoverageEndDate IS NULL)
				AND APC.eeApprovalFlagID = 1 
				AND Opt.OptOutFlag = 0 
				AND (((Opt.PCP1Flag > 0) AND (APC.PCPName1 IS NULL or APC.PCPName1 = '')) OR (Opt.PCP2Flag > 0 AND (APC.PCPName2 IS NULL or APC.PCPName2 = '')))

		-- Current Benefits For Dependent --
		INSERT INTO #Temp
		SELECT  Distinct 'Dependent', EL.Name, ER.Name, P.LastName, P.FirstName, D.LastName, D.FirstName, P.SSN, P.Email, P.HomePhone, Prod.ProductName, 
				PC.CoverageChangeDate, DC.PCPName1,	DC.PCPName2, DC.EstPCP1Patient,	DC.EstPCP2Patient,	@PCPReportType
		FROM    Employers ER
				INNER JOIN Persons P ON P.EmployersID = ER.EmployersID
				INNER JOIN Dependents D ON D.PersonsID = P.PersonsID
				INNER JOIN EmpLocationAdmin EA ON EA.EmployersLocationID = P.EmployersLocationID
				INNER Join EmployersLocation EL ON EL.EmployersLocationID = EA.EmployersLocationID
				INNER Join PersonCoverage PC ON PC.PersonsID = P.PersonsID
				INNER Join DependentCoverage DC ON DC.PersonsCoverageID = PC.PersonsCoverageID and D.DependentsID = DC.DependentsID
				INNER Join Products PROD ON PROD.ProductsID = PC.ProductsID
				INNER Join Options Opt ON Opt.OptionsID = PC.OptionsID
		WHERE	ER.EmployersID = @EmployersID
				AND EA.AdministrationID = @AdminID
				AND P.EmployersLocationID IN (Coalesce(@LocationID, P.EmployersLocationID))
				AND (P.TerminationDate > @ReportDate or P.TerminationDate IS NULL)
				AND P.SSN IS NOT NULL 
				AND (PC.ProdOptCovTerminationDate > @ReportDate or PC.ProdOptCovTerminationDate Is NULL)
				AND Opt.OptOutFlag = 0 
				AND (((Opt.PCP1Flag > 0) AND (DC.PCPName1 IS NULL or DC.PCPName1 = '')) OR (Opt.PCP2Flag > 0 AND (DC.PCPName2 IS NULL or DC.PCPName2 = '')))

		-- New Benefits For Dependent --
		INSERT INTO #Temp
		SELECT  Distinct 'Dependent', EL.Name, ER.Name, P.LastName, P.FirstName, D.LastName, D.FirstName, P.SSN, P.Email, P.HomePhone, Prod.ProductName, 
				ADC.CoverageChangeDate, ADC.PCPName1,	ADC.PCPName2, ADC.EstPCP1Patient,	ADC.EstPCP2Patient,	@PCPReportType
		FROM    Employers ER
				INNER JOIN Persons P ON P.EmployersID = ER.EmployersID
				INNER JOIN Dependents D ON D.PersonsID = P.PersonsID
				INNER JOIN EmpLocationAdmin EA ON EA.EmployersLocationID = P.EmployersLocationID
				INNER Join EmployersLocation EL ON EL.EmployersLocationID = EA.EmployersLocationID
				INNER Join AppPersonCoverage PC ON PC.PersonsID = P.PersonsID
				INNER Join AppDependentCoverage ADC ON ADC.PersonsCoverageID = PC.PersonsCoverageID and D.DependentsID = ADC.DependentsID
				INNER Join Products PROD ON PROD.ProductsID = PC.ProductsID
				INNER Join Options Opt ON Opt.OptionsID = PC.OptionsID
		WHERE	ER.EmployersID = @EmployersID
				AND EA.AdministrationID = @AdminID
				AND P.EmployersLocationID IN (Coalesce(@LocationID, P.EmployersLocationID))
				AND (P.TerminationDate > @ReportDate or P.TerminationDate IS NULL)
				AND P.SSN IS NOT NULL 
				AND (PC.ProdOptCovTerminationDate > @ReportDate or PC.ProdOptCovTerminationDate Is NULL)
				AND ADC.eeApprovalFlagID = 1
				AND (ADC.CoverageEndDate > @ReportDate or ADC.CoverageEndDate IS NULL)
				AND Opt.OptOutFlag = 0 
				AND (((Opt.PCP1Flag > 0) AND (ADC.PCPName1 IS NULL or ADC.PCPName1 = '')) OR (Opt.PCP2Flag > 0 AND (ADC.PCPName2 IS NULL or ADC.PCPName2 = '')))
	END
ELSE IF @PCPReportType = 2  -- Employees Not Missing a PCP --
	BEGIN 
		-- Current Benefits for Employee --
		INSERT INTO #Temp
		SELECT  Distinct 'Employee', EL.Name, ER.Name, P.LastName, P.FirstName, P.LastName,	P.FirstName, P.SSN, P.Email, P.HomePhone, Prod.ProductName, 
				PC.CoverageChangeDate, PC.PCPName1,	PC.PCPName2, PC.EstPCP1Patient,	PC.EstPCP2Patient,	@PCPReportType
		FROM    Employers ER
				INNER JOIN Persons P ON P.EmployersID = ER.EmployersID
				INNER JOIN EmpLocationAdmin EA ON EA.EmployersLocationID = P.EmployersLocationID
				INNER Join EmployersLocation EL ON EL.EmployersLocationID = EA.EmployersLocationID
				INNER Join PersonCoverage PC ON PC.PersonsID = P.PersonsID
				INNER Join Products Prod ON Prod.ProductsID = PC.ProductsID
				INNER Join Options Opt ON Opt.OptionsID = PC.OptionsID
		WHERE 	ER.EmployersID = @EmployersID
				AND EA.AdministrationID = @AdminID
				AND P.EmployersLocationID IN (Coalesce(@LocationID, P.EmployersLocationID))
				AND (P.TerminationDate > @ReportDate or P.TerminationDate IS NULL)
				AND P.SSN IS NOT NULL
				AND (PC.ProdOptCovTerminationDate > @ReportDate or PC.ProdOptCovTerminationDate Is NULL)
				AND (PC.CoverageEndDate > @ReportDate or PC.CoverageEndDate IS NULL)  
				AND Opt.OptOutFlag = 0 
				AND ((Opt.PCP1Flag > 0 AND (PC.PCPName1 IS NOT NULL AND PC.PCPName1 <> '')) OR (Opt.PCP2Flag > 0 AND (PC.PCPName2 IS NOT NULL AND PC.PCPName2 <> '')))

		-- New Benefits For Employee
		INSERT INTO #Temp
		SELECT  Distinct 'Employee', EL.Name, ER.Name, P.LastName, P.FirstName, P.LastName,	P.FirstName, P.SSN, P.Email, P.HomePhone, Prod.ProductName, 
				APC.CoverageChangeDate, APC.PCPName1,	APC.PCPName2, APC.EstPCP1Patient,	APC.EstPCP2Patient,	@PCPReportType
		FROM    Employers ER
				INNER JOIN Persons P ON P.EmployersID = ER.EmployersID
				INNER JOIN EmpLocationAdmin EA ON EA.EmployersLocationID = P.EmployersLocationID
				INNER Join EmployersLocation EL ON EL.EmployersLocationID = EA.EmployersLocationID
				INNER Join AppPersonCoverage APC ON APC.PersonsID = P.PersonsID
				INNER Join Products Prod ON PROD.ProductsID = APC.ProductsID
				INNER Join Options Opt ON Opt.OptionsID = APC.OptionsID
		WHERE	ER.EmployersID = @EmployersID
				AND EA.AdministrationID = @AdminID
				AND P.EmployersLocationID IN (Coalesce(@LocationID, P.EmployersLocationID))
				AND (P.TerminationDate > @ReportDate or P.TerminationDate IS NULL)
				AND P.SSN IS NOT NULL
				AND (APC.ProdOptCovTerminationDate > @ReportDate or APC.ProdOptCovTerminationDate Is NULL)
				AND (APC.CoverageEndDate > @ReportDate or APC.CoverageEndDate IS NULL)
				AND APC.eeApprovalFlagID = 1 
				AND Opt.OptOutFlag = 0 
				AND ((Opt.PCP1Flag > 0 AND (APC.PCPName1 IS NOT NULL AND APC.PCPName1 <> '')) OR (Opt.PCP2Flag > 0 AND (APC.PCPName2 IS NOT NULL AND APC.PCPName2 <> '')))

		-- Current Benefits For Dependent --
		INSERT INTO #Temp
		SELECT  Distinct 'Dependent', EL.Name, ER.Name, P.LastName, P.FirstName, D.LastName, D.FirstName, P.SSN, P.Email, P.HomePhone, Prod.ProductName, 
				PC.CoverageChangeDate, DC.PCPName1,	DC.PCPName2, DC.EstPCP1Patient,	DC.EstPCP2Patient,	@PCPReportType
		FROM    Employers ER
				INNER JOIN Persons P ON P.EmployersID = ER.EmployersID
				INNER JOIN Dependents D ON D.PersonsID = P.PersonsID
				INNER JOIN EmpLocationAdmin EA ON EA.EmployersLocationID = P.EmployersLocationID
				INNER Join EmployersLocation EL ON EL.EmployersLocationID = EA.EmployersLocationID
				INNER Join PersonCoverage PC ON PC.PersonsID = P.PersonsID
				INNER Join DependentCoverage DC ON DC.PersonsCoverageID = PC.PersonsCoverageID and D.DependentsID = DC.DependentsID
				INNER Join Products PROD ON PROD.ProductsID = PC.ProductsID
				INNER Join Options Opt ON Opt.OptionsID = PC.OptionsID
		WHERE	ER.EmployersID = @EmployersID
				AND EA.AdministrationID = @AdminID
				AND P.EmployersLocationID IN (Coalesce(@LocationID, P.EmployersLocationID))
				AND (P.TerminationDate > @ReportDate or P.TerminationDate IS NULL)
				AND P.SSN IS NOT NULL 
				AND (PC.ProdOptCovTerminationDate > @ReportDate or PC.ProdOptCovTerminationDate Is NULL)
				AND Opt.OptOutFlag = 0 
				AND ((Opt.PCP1Flag > 0 AND (DC.PCPName1 IS NOT NULL AND DC.PCPName1 <> '')) OR (Opt.PCP2Flag > 0 AND (DC.PCPName2 IS NOT NULL AND DC.PCPName2 <> '')))

		-- New Benefits For Dependent --
		INSERT INTO #Temp
		SELECT  Distinct 'Dependent', EL.Name, ER.Name, P.LastName, P.FirstName, D.LastName, D.FirstName, P.SSN, P.Email, P.HomePhone, Prod.ProductName, 
				ADC.CoverageChangeDate, ADC.PCPName1,	ADC.PCPName2, ADC.EstPCP1Patient,	ADC.EstPCP2Patient,	@PCPReportType
		FROM    Employers ER
				INNER JOIN Persons P ON P.EmployersID = ER.EmployersID
				INNER JOIN Dependents D ON D.PersonsID = P.PersonsID
				INNER JOIN EmpLocationAdmin EA ON EA.EmployersLocationID = P.EmployersLocationID
				INNER Join EmployersLocation EL ON EL.EmployersLocationID = EA.EmployersLocationID
				INNER Join AppPersonCoverage PC ON PC.PersonsID = P.PersonsID
				INNER Join AppDependentCoverage ADC ON ADC.PersonsCoverageID = PC.PersonsCoverageID and D.DependentsID = ADC.DependentsID
				INNER Join Products PROD ON PROD.ProductsID = PC.ProductsID
				INNER Join Options Opt ON Opt.OptionsID = PC.OptionsID
		WHERE	ER.EmployersID = @EmployersID
				AND EA.AdministrationID = @AdminID
				AND P.EmployersLocationID IN (Coalesce(@LocationID, P.EmployersLocationID))
				AND (P.TerminationDate > @ReportDate or P.TerminationDate IS NULL)
				AND P.SSN IS NOT NULL 
				AND (PC.ProdOptCovTerminationDate > @ReportDate or PC.ProdOptCovTerminationDate Is NULL)
				AND ADC.eeApprovalFlagID = 1
				AND (ADC.CoverageEndDate > @ReportDate or ADC.CoverageEndDate IS NULL)
				AND Opt.OptOutFlag = 0 
				AND ((Opt.PCP1Flag > 0 AND (ADC.PCPName1 IS NOT NULL AND ADC.PCPName1 <> '')) OR (Opt.PCP2Flag > 0 AND (ADC.PCPName2 IS NOT NULL AND ADC.PCPName2 <> '')))
	END

SELECT	DependentEmployee [Dependent or Employee],
		LocationName [Location],
		EELastName [EE Last Name],
		EEFirstName [EE First Name],
		DepLastName [Dependent Last Name],
		DepFirstName [Dependent First Name],
		SSN,
		Email,
		HomePhone [Phone Number],
		ProductName [Product],
		EffectiveDate [Coverage Effective Date],
		PCPName1 [PCP1],
		PCPName2 [PCP2],
		CASE EstPCP1Patient WHEN 0 THEN 'No' WHEN 1 THEN 'Yes' ELSE '' END [Existing PCP1 Patient],
		CASE EstPCP2Patient WHEN 0 THEN 'No' WHEN 1 THEN 'Yes' ELSE '' END [Existing PCP2 Patient]
FROM	#Temp
ORDER BY LocationName, EELastName, EEFirstName, ProductName