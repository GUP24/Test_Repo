SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/****** Object:  Stored Procedure dbo.stp_S_DependentRelationsDepList    Script Date: 6/5/2002 2:49:23 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_DependentRelationsDepList]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_DependentRelationsDepList]
GO
/****** Object:  Stored Procedure dbo.stp_S_DependentRelationsDepList    Script Date: 05/01/2002 3:08:17 PM ******/
CREATE Procedure stp_S_DependentRelationsDepList
WITH ENCRYPTION
as
/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 4/30/2002
	Created By			: Yogesh P
	Description			: This Procedure returns the List of Dependencies associated with the DependentRelationID

	Modification Date	:
	Modified By			:
	Description			:
**/
SET NOCOUNT ON
	Select CNFDependentRelationID as IfRelationID ,CNFDependencyID as NoRelationID from CNF_DependentRelations 
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

