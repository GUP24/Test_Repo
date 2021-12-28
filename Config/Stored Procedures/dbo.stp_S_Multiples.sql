SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.stp_S_Multiples    Script Date: 6/5/2002 2:49:24 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_Multiples]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_Multiples]
GO


/****** Object:  Stored Procedure dbo.stp_S_Multiples    Script Date: 05/01/2002 3:08:18 PM ******/

Create Procedure stp_S_Multiples
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		:
	Created By		:
	Description		:

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(500)

BEGIN
	SET NOCOUNT ON

	Set @cmd = 'Select ProductsID,ProductName from Dev4_Campus.dbo.Products Where EmployersID = 1   '
	Set @cmd = @cmd + 'Select OptionsID,OptionName from Dev4_Campus.dbo.Options Where EmployersID = 1   '
		
	Exec (@cmd)

END



GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

