if exists (select * from sysobjects where id = object_id(N'[dbo].[RollOver_BulkMove_TriggerEnable]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[RollOver_BulkMove_TriggerEnable]
GO



/******************************************************************
Purpose :	This Proc will re-enable the triggers on the following tables that were disabled for AE:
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



CREATE PROCEDURE [dbo].[RollOver_BulkMove_TriggerEnable]

AS
	
	-- DiscontinuedProductsOptions --
		
	ALTER TABLE Products 
		ENABLE TRIGGER 
			ALL
	--PRINT	'Enabled all triggers on Products'
		
	ALTER TABLE Options 
		ENABLE TRIGGER 
			ALL
	--PRINT	'Enabled all triggers on Options'	
	
	
	-- MoveEmployer --
	
	ALTER TABLE EmployerSalaryLabel 
		ENABLE TRIGGER 
			ALL
	--PRINT	'Enabled all triggers on EmployerSalaryLabel'
	
	ALTER TABLE EmployersZipCodes 
		ENABLE TRIGGER 
			ALL
	--PRINT	'Enabled all triggers on EmployersZipCodes'
	
	ALTER TABLE PayCycle 
		ENABLE TRIGGER 
			ALL
	--PRINT	'Enabled all triggers on PayCycle'
	
	ALTER TABLE PayCalendar 
		ENABLE TRIGGER 
			ALL
	--PRINT	'Enabled all triggers on PayCalendar'
	

	-- MoveConfig --
	
	--ALTER TABLE Products 
	--	ENABLE TRIGGER 
	--		ALL
	--PRINT	'Enabled all trigger on Products'
	
	ALTER TABLE AgeEmpProductCarrier 
		ENABLE TRIGGER 
			ALL
	--PRINT	'Enabled all triggers on AgeEmpProductCarrier'
	
	ALTER TABLE DependencyProducts 
		ENABLE TRIGGER 
			ALL
	--PRINT	'Enabled all triggers on DependencyProducts'
	
	ALTER TABLE SegmentedCoverageAmount 
		ENABLE TRIGGER 
			ALL
	--PRINT	'Enabled all triggers on SegmentedCoverageAmount'
	
	ALTER TABLE EventsProductsConfig 
		ENABLE TRIGGER 
			ALL
	--PRINT	'Enabled all triggers on EventsProductsConfig'
	
	ALTER TABLE EmployersWaitingRule 
		ENABLE TRIGGER 
			ALL
	--PRINT	'Enabled all triggers on EmployersWaitingRule'
	
	ALTER TABLE Options 
		ENABLE TRIGGER 
			ALL
	--PRINT	'Enabled all triggers on Options'
	
	ALTER TABLE DefaultProductCoverage 
		ENABLE TRIGGER 
			ALL
	--PRINT	'Enabled all triggers on DefaultProductCoverage'
	
	ALTER TABLE OptionsLevels 
		ENABLE TRIGGER 
			ALL
	--PRINT	'Enabled all triggers on OptionsLevels'
	
	ALTER TABLE OptionsLevelsText 
		ENABLE TRIGGER 
			ALL
	--PRINT	'Enabled all triggers on OptionsLevelsText'
	
	ALTER TABLE ClassesOptions 
		ENABLE TRIGGER 
			ALL
	--PRINT	'Enabled all triggers on ClassesOptions'
	
	ALTER TABLE OptionsCoverageLevels 
		ENABLE TRIGGER 
			ALL
	--PRINT	'Enabled all triggers on OptionsCoverageLevels'
	
	ALTER TABLE EmployersNegativesOptions 
		ENABLE TRIGGER 
			ALL
	--PRINT	'Enabled all triggers on EmployersNegativesOptions'
	
	ALTER TABLE EmployersLocationOptions 
		ENABLE TRIGGER 
			ALL
	--PRINT	'Enabled all triggers on EmployersLocationOptions'
	
	ALTER TABLE EmployersStateOptions 
		ENABLE TRIGGER 
			ALL
	--PRINT	'Enabled all triggers on EmployersStateOptions'
	
	ALTER TABLE EmployersZipCodesOptions 
		ENABLE TRIGGER 
			ALL
	--PRINT	'Enabled all triggers on EmployersZipCodesOptions'
	
	ALTER TABLE Exg_Column_Map 
		ENABLE TRIGGER 
			ALL
	--PRINT	'Enabled all triggers on Exg_Column_Map'
	
	ALTER TABLE Formula 
		ENABLE TRIGGER 
			ALL
	--PRINT	'Enabled all triggers on Formula'
	
	ALTER TABLE FormulaValues 
		ENABLE TRIGGER 
			ALL
	--PRINT	'Enabled all triggers on FormulaValues'
	
	ALTER TABLE FormulaValuesCosts 
		ENABLE TRIGGER 
			ALL
	--PRINT	'Enabled all triggers on FormulaValuesCosts'
	

	-- MoveCensus --
	
	ALTER TABLE DependentCoverage 
		ENABLE TRIGGER 
			ALL
	--PRINT	'Enabled all triggers on DependentCoverage'
	
	ALTER TABLE Persons 
		ENABLE TRIGGER 
			ALL
	--PRINT	'Enabled all triggers on Persons'
	
	ALTER TABLE PersonSalaryValue 
		ENABLE TRIGGER 
			ALL
	--PRINT	'Enabled all triggers on PersonSalaryValue'
	
	ALTER TABLE DependentCoverageProductOption 
		ENABLE TRIGGER 
			ALL
	--PRINT	'Enabled all triggers on DependentCoverageProductOption'
	
	ALTER TABLE PersonCoverage 
		ENABLE TRIGGER 
			ALL
	--PRINT	'Enabled all triggers on PersonCoverage'
	
	ALTER TABLE AppPersonCoverage 
		ENABLE TRIGGER 
			ALL
	--PRINT	'Enabled all triggers on AppPersonCoverage'
	
	ALTER TABLE PersonsLevelCoverage 
		ENABLE TRIGGER 
			ALL
	--PRINT	'Enabled all triggers on PersonsLevelCoverage'
	
	ALTER TABLE AppPersonsLevelCoverage 
		ENABLE TRIGGER 
			ALL
	--PRINT	'Enabled all triggers on AppPersonsLevelCoverage'
	
	ALTER TABLE DependentCoverage 
		ENABLE TRIGGER 
			ALL
	--PRINT	'Enabled all triggers on DependentCoverage'
	
	ALTER TABLE AppDependentCoverage 
		ENABLE TRIGGER 
			ALL
	--PRINT	'Enabled all triggers on AppDependentCoverage'
	
	ALTER TABLE BeneficiaryCoveragePercents 
		ENABLE TRIGGER 
			ALL
	--PRINT	'Enabled all triggers on BeneficiaryCoveragePercents'
	
	ALTER TABLE PendingPersCoverage 
		ENABLE TRIGGER 
			ALL
	--PRINT	'Enabled all triggers on PendingPersCoverage'
			
				
	PRINT	'Enabled all triggers pertinent to Rollover'	
	
RETURN

GO
