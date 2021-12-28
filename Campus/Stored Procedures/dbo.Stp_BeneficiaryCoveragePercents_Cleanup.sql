
if exists (select * from sysobjects where id = object_id(N'[dbo].[Stp_BeneficiaryCoveragePercents_Cleanup]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[Stp_BeneficiaryCoveragePercents_Cleanup]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

CREATE PROCEDURE dbo.Stp_BeneficiaryCoveragePercents_Cleanup
@PersonsID int,
@ProductsID int,
@EmployersID int

AS

/********************************************************************************
FOR:		[To Verify and Delete Beneficiary Allocations when the coverage is rejected]
CAMPUS VERSION: [5.5]
DATE CREATED:	[4/6/2004]
AUTHOR: 	[Subhash Darisipudi]

MODIFICATION HISTORY:
DATE       MODIFIED BY         DESCRIPTION
________________________________________________________________________________
[Date]	   [Your Name]         [Description of Change]

********************************************************************************/

If Exists(Select PC.* from PendingPersCoverage PC inner join Options O ON PC.ProductsID = O.ProductsID And PC.OptionsID = O.OptionsID And PC.EmployersID = O.EmployersID 
	Where PC.PersonsID = @PersonsID And PC.ProductsID = @ProductsID And PC.EmployersID = @EmployersID And O.OptoutFlag <> 1)
	OR
  Exists(Select PC.* from AppPersonCoverage PC inner join Options O ON PC.ProductsID = O.ProductsID And PC.OptionsID = O.OptionsID And PC.EmployersID = O.EmployersID 
	Where PC.PersonsID = @PersonsID And PC.ProductsID = @ProductsID And PC.EmployersID = @EmployersID And O.OptoutFlag <> 1)
	OR
  Exists(Select PC.* from PersonCoverage PC inner join Options O ON PC.ProductsID = O.ProductsID And PC.OptionsID = O.OptionsID And PC.EmployersID = O.EmployersID 
	Where PC.PersonsID = @PersonsID And PC.ProductsID = @ProductsID And PC.EmployersID = @EmployersID And O.OptoutFlag <> 1)
	Begin
	-- do not delete the beneficiary coverage allocation
	Select @PersonsID
	End
Else
	Begin
	Delete from BeneficiaryCoveragePercents Where PersonsID = @PersonsID And ProductsID = @ProductsID And EmployersID = @EmployersID
	End

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
