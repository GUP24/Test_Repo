SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_GetFlexInformation]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_GetFlexInformation]
GO

Create Procedure stp_GetFlexInformation
	@EmployersID int,
	@PersonsID int,
	@ProductsID int,
	@NYFlag tinyint = 0
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 	: 2/5/2004
	Created By		: yogesh
	Description		: this procedure returns the basic 

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
End Test Variable Definition **/


BEGIN
	
	If @NYFlag = 0
		Select o.OptionName,
		pc.PayPeriodCostPost  as Cost from PersonCoverage pc INNER JOIN
		Options o ON  pc.OptionsID = o.OptionsID INNER JOIN Employers e ON e.EmployersID = pc.EmployersID
		Where pc.PersonsID = @PersonsID and pc.EmployersID = @EmployersID and pc.ProductsID = @ProductsID
	Else If @NYFlag = 1
		Select o.OptionName,
		pc.PayPeriodCostPost as Cost from NextYearPersonCoverage pc INNER JOIN
		NextYearOptions o ON  pc.OptionsID = o.OptionsID INNER JOIN Employers e ON e.EmployersID = pc.EmployersID
		Where pc.PersonsID = @PersonsID and pc.EmployersID = @EmployersID and pc.ProductsID = @ProductsID
END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
Grant Execute on stp_GetFlexInformation to eeCampus
GO
