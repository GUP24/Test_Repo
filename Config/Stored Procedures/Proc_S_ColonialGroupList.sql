SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_ColonialGroupList]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_ColonialGroupList]
GO
Create Procedure stp_S_ColonialGroupList
WITH ENCRYPTION
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 7/31/2002
	Created By			: Yogesh P
	Description				: This Proedure returns a listr of Colonial Benefit Group Names

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
End Test Variable Definition **/

BEGIN
	Select ColonialBenefitGroupID,ColonialBenefitGroupName,DefaultFlag from CNF_ColonialBenefitGroupName Order By DefaultFlag Desc
END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

