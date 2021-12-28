SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.stp_S_DynamicColumnsDepList    Script Date: 6/5/2002 2:49:23 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_DynamicColumnsDepList]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_DynamicColumnsDepList]
GO


/****** Object:  Stored Procedure dbo.stp_S_DynamicColumnsDepList    Script Date: 05/01/2002 3:08:17 PM ******/

Create Procedure stp_S_DynamicColumnsDepList
	
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 4/8/2002
	Created By		: Yogesh P
	Description		: This Procedure returns the List of Dependencies for a specific DynamicColumnsID

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
End Test Variable Definition **/


BEGIN
SET NOCOUNT ON
	Select eeDynamicColumnsID as PrimaryDynamicColumnsID,DepeeDynamicColumnsID as DependencyDynamicColumnsID from CNF_DependentDynamicColumns	

END



GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

