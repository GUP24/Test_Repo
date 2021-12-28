if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[stp_S_PICampusValue]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_PICampusValue]
GO

SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

CREATE PROCEDURE dbo.stp_S_PICampusValue
	@intEmployersID int,
	@eeColumnID int,
	@CNFServerInfoID int

AS
/********************************************************************************
FOR:		stp_S_PICampusValue
VERSION: 1.0
DATE CREATED:	4/21/2006
AUTHOR: 	Carlis Knight
PURPOSE:	Return the list of possible Campus Values to map (Exchange Product)

DATE		MODIFIED BY	DESCRIPTION

***********************************************************************************/

SET NOCOUNT ON

-- Begin Test Data
--DECLARE	@intEmployersID int, @eeColumnID int, @CNFServerInfoID int
--SELECT 	@intEmployersID = 161, @eeColumnID = 1, @CNFServerInfoID = 1
-- End Test Data

DECLARE @CampDBName varchar(50)
DECLARE @cmd nvarchar(1000)

EXEC stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName OUTPUT

If (@eeColumnID = 1)
	SET @cmd =    N'SELECT	eeClassID AS CampusValue, ClassName AS CampusValueName 
			FROM 	'+ltrim(@CampDBName)+'.dbo.Classes 
			WHERE 	EmployersID = '+ltrim(@intEmployersID)

Else If (@eeColumnID = 2)
	SET @cmd =    N'SELECT	EmployersLocationID AS CampusValue, Name AS CampusValueName 
			FROM 	'+ltrim(@CampDBName)+'.dbo.EmployersLocation 
			WHERE 	EmployersID = '+ltrim(@intEmployersID)

Else If (@eeColumnID = 3)
	SET @cmd =    N'SELECT	eeGenderID AS CampusValue, GenderName AS CampusValueName 
			FROM 	'+ltrim(@CampDBName)+'.dbo.eeGender'

Else If (@eeColumnID = 4)
	SET @cmd =    N'SELECT	ProductsID AS CampusValue, ProductName AS CampusValueName 
			FROM 	'+ltrim(@CampDBName)+'.dbo.Products 
			WHERE 	EmployersID = '+ltrim(@intEmployersID)+
				' AND eeProductTypeID = 9'
		
Else If (@eeColumnID = 5)
	SET @cmd =    N'SELECT	OptionsID AS CampusValue, OptionName AS CampusValueName 
			FROM 	'+ltrim(@CampDBName)+'.dbo.Options o
				INNER JOIN '+ltrim(@CampDBName)+'.dbo.Products p ON o.ProductsID = p.ProductsID
			WHERE 	o.EmployersID = '+ltrim(@intEmployersID)+
				' AND eeProductTypeID = 9'
		
Else If (@eeColumnID = 6)
	SET @cmd =    N'SELECT	OptionsID AS CampusValue, OptionName AS CampusValueName
			FROM 	'+ltrim(@CampDBName)+'.dbo.NextYearOptions o
				INNER JOIN '+ltrim(@CampDBName)+'.dbo.NextYearProducts p ON o.ProductsID = p.ProductsID
			WHERE 	o.EmployersID = '+ltrim(@intEmployersID)+
				' AND eeProductTypeID = 9'
		
Else If (@eeColumnID = 7)
	SET @cmd =    N'SELECT	ProductsID AS CampusValue, ProductName AS CampusValueName
			FROM 	'+ltrim(@CampDBName)+'.dbo.NextYearProducts
			WHERE 	EmployersID = '+ltrim(@intEmployersID)+
				' AND eeProductTypeID = 9'
		
EXEC sp_executeSQL @cmd

GO
SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

