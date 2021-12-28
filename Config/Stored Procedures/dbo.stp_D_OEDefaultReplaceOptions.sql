SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.stp_D_OEDefaultReplaceOptions    Script Date: 6/5/2002 2:49:19 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_D_OEDefaultReplaceOptions]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_D_OEDefaultReplaceOptions]
GO


/****** Object:  Stored Procedure dbo.stp_D_OEDefaultReplaceOptions    Script Date: 05/01/2002 3:05:48 PM ******/

Create Procedure stp_D_OEDefaultReplaceOptions
	@ProductsID int,
	@OptionsID int,
	@CNFServerInfoID int,
	@ReturnCode int Output
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 4/29/2002
	Created By		: Yogesh P
	Description		: This Procedure deletes the OEDefaultReplaceOptions

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(700)

Set @ReturnCode = -1
BEGIN
	
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output

	Set @cmd = 'Delete from '+ltrim(@CampDBName)+'.dbo.OEDefaultReplaceOptions Where ProductsID = '+ltrim(@ProductsID)+' and 
				OptionsID = '+ltrim(@OptionsID)
	Exec (@cmd)

	Set @ReturnCode = 0

END



GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

