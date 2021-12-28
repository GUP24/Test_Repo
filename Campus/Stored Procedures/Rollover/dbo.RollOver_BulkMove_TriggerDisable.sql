if exists (select * from sysobjects where id = object_id(N'[dbo].[RollOver_BulkMove_TriggerDisable]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[RollOver_BulkMove_TriggerDisable]
GO



/******************************************************************
Purpose :	This Proc will disable the triggers on the following tables for AE:
				-- DiscontinuedProductsOptions --
				Products
				Options
				-- MoveEmployer --
				EmployerSalaryLabel
				EmployersZipCodes
				PayCycle
				PayCalendar
				-- MoveConfig --
				Products
				AgeEmpProductCarrier
				DependencyProducts
				SegmentedCoverageAmount
				EventsProductsConfig
				EmployersWaitingRule
				Options
				DefaultProductCoverage
				OptionsLevels
				OptionsLevelsText
				ClassesOptions
				OptionsCoverageLevels
				EmployersNegativesOptions
				EmployersLocationOptions
				EmployersStateOptions
				EmployersZipCodesOptions
				Exg_Column_Map
				Formula
				FormulaValues
				FormulaValuesCosts
				-- MoveCensus --
				DependentCoverage
				Persons
				PersonSalaryValue
				DependentCoverageProductOption
				PersonCoverage
				AppPersonCoverage
				PersonsLevelCoverage
				AppPersonsLevelCoverage
				DependentCoverage
				AppDependentCoverage
				BeneficiaryCoveragePercents
				PendingPersCoverage
				

Authors	:	Bobby Viall			06/20/2007

*******************************************************************/



CREATE PROCEDURE [dbo].[RollOver_BulkMove_TriggerDisable]

AS

	-- DiscontinuedProductsOptions --
		
	ALTER TABLE Products 
		DISABLE TRIGGER 
			ALL
	--PRINT	'Disabled all triggers on Products'
		
	ALTER TABLE Options 
		DISABLE TRIGGER 
			ALL
	--PRINT	'Disabled all triggers on Options'	
	
	
	-- MoveEmployer --
	
	ALTER TABLE EmployerSalaryLabel 
		DISABLE TRIGGER 
			ALL
	--PRINT	'Disabled all triggers on EmployerSalaryLabel'
	
	ALTER TABLE EmployersZipCodes 
		DISABLE TRIGGER 
			ALL
	--PRINT	'Disabled all triggers on EmployersZipCodes'
	
	ALTER TABLE PayCycle 
		DISABLE TRIGGER 
			ALL
	--PRINT	'Disabled all triggers on PayCycle'
	
	ALTER TABLE PayCalendar 
		DISABLE TRIGGER 
			ALL
	--PRINT	'Disabled all triggers on PayCalendar'
	
	
	-- MoveConfig --
	
	--ALTER TABLE Products 
	--	DISABLE TRIGGER 
	--		ALL
	--PRINT	'Disabled all triggers on Products'
	
	ALTER TABLE AgeEmpProductCarrier 
		DISABLE TRIGGER 
			ALL
	--PRINT	'Disabled all triggers on AgeEmpProductCarrier'
	
	ALTER TABLE DependencyProducts 
		DISABLE TRIGGER 
			ALL
	--PRINT	'Disabled all triggers on DependencyProducts'
	
	ALTER TABLE SegmentedCoverageAmount 
		DISABLE TRIGGER 
			ALL
	--PRINT	'Disabled all triggers on SegmentedCoverageAmount'
	
	ALTER TABLE EventsProductsConfig 
		DISABLE TRIGGER 
			ALL
	--PRINT	'Disabled all triggers on EventsProductsConfig'
	
	ALTER TABLE EmployersWaitingRule 
		DISABLE TRIGGER 
			ALL
	--PRINT	'Disabled all triggers on EmployersWaitingRule'
	
	ALTER TABLE Options 
		DISABLE TRIGGER 
			ALL
	--PRINT	'Disabled all triggers on Options'
	
	ALTER TABLE DefaultProductCoverage 
		DISABLE TRIGGER 
			ALL
	--PRINT	'Disabled all triggers on DefaultProductCoverage'
	
	ALTER TABLE OptionsLevels 
		DISABLE TRIGGER 
			ALL
	--PRINT	'Disabled all triggers on OptionsLevels'
	
	ALTER TABLE OptionsLevelsText 
		DISABLE TRIGGER 
			ALL
	--PRINT	'Disabled all triggers on OptionsLevelsText'
	
	ALTER TABLE ClassesOptions 
		DISABLE TRIGGER 
			ALL
	--PRINT	'Disabled all triggers on ClassesOptions'
	
	ALTER TABLE OptionsCoverageLevels 
		DISABLE TRIGGER 
			ALL
	--PRINT	'Disabled all triggers on OptionsCoverageLevels'
	
	ALTER TABLE EmployersNegativesOptions 
		DISABLE TRIGGER 
			ALL
	--PRINT	'Disabled all triggers on EmployersNegativesOptions'
	
	ALTER TABLE EmployersLocationOptions 
		DISABLE TRIGGER 
			ALL
	--PRINT	'Disabled all triggers on EmployersLocationOptions'
	
	ALTER TABLE EmployersStateOptions 
		DISABLE TRIGGER 
			ALL
	--PRINT	'Disabled all triggers on EmployersStateOptions'
	
	ALTER TABLE EmployersZipCodesOptions 
		DISABLE TRIGGER 
			ALL
	--PRINT	'Disabled all triggers on EmployersZipCodesOptions'
	
	ALTER TABLE Exg_Column_Map 
		DISABLE TRIGGER 
			ALL
	--PRINT	'Disabled all triggers on Exg_Column_Map'
	
	ALTER TABLE Formula 
		DISABLE TRIGGER 
			ALL
	--PRINT	'Disabled all triggers on Formula'
	
	ALTER TABLE FormulaValues 
		DISABLE TRIGGER 
			ALL
	--PRINT	'Disabled all triggers on FormulaValues'
	
	ALTER TABLE FormulaValuesCosts 
		DISABLE TRIGGER 
			ALL
	--PRINT	'Disabled all triggers on FormulaValuesCosts'
	

	-- MoveCensus --
	
	ALTER TABLE DependentCoverage 
		DISABLE TRIGGER 
			ALL
	--PRINT	'Disabled all triggers on DependentCoverage'
	
	ALTER TABLE Persons 
		DISABLE TRIGGER 
			ALL
	--PRINT	'Disabled all triggers on Persons'
	
	ALTER TABLE PersonSalaryValue 
		DISABLE TRIGGER 
			ALL
	--PRINT	'Disabled all triggers on PersonSalaryValue'
	
	ALTER TABLE DependentCoverageProductOption 
		DISABLE TRIGGER 
			ALL
	--PRINT	'Disabled all triggers on DependentCoverageProductOption'
	
	ALTER TABLE PersonCoverage 
		DISABLE TRIGGER 
			ALL
	--PRINT	'Disabled all triggers on PersonCoverage'
	
	ALTER TABLE AppPersonCoverage 
		DISABLE TRIGGER 
			ALL
	--PRINT	'Disabled all triggers on AppPersonCoverage'
	
	ALTER TABLE PersonsLevelCoverage 
		DISABLE TRIGGER 
			ALL
	--PRINT	'Disabled all triggers on PersonsLevelCoverage'
	
	ALTER TABLE AppPersonsLevelCoverage 
		DISABLE TRIGGER 
			ALL
	--PRINT	'Disabled all triggers on AppPersonsLevelCoverage'
	
	ALTER TABLE DependentCoverage 
		DISABLE TRIGGER 
			ALL
	--PRINT	'Disabled all triggers on DependentCoverage'
	
	ALTER TABLE AppDependentCoverage 
		DISABLE TRIGGER 
			ALL
	--PRINT	'Disabled all triggers on AppDependentCoverage'
	
	ALTER TABLE BeneficiaryCoveragePercents 
		DISABLE TRIGGER 
			ALL
	--PRINT	'Disabled all triggers on BeneficiaryCoveragePercents'
	
	ALTER TABLE PendingPersCoverage 
		DISABLE TRIGGER 
			ALL
	--PRINT	'Disabled all triggers on PendingPersCoverage'
			
				
	PRINT	'Disabled all triggers pertinent to Rollover'		
	
RETURN

GO
	