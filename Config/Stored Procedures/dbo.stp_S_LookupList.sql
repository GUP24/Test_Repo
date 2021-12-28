SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.stp_S_LookupList    Script Date: 6/5/2002 2:49:24 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_LookupList]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_LookupList]
GO


/****** Object:  Stored Procedure dbo.stp_S_LookupList    Script Date: 05/01/2002 3:08:18 PM ******/

Create Procedure stp_S_LookupList
	@CNFFeatureID int,
	@NYFlag tinyint = 0
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 2/5/2002
	Created By		: Yogesh P
	Description		: This Procedure returns a List of Values to be used in the Drop Downs on the Configure Web Pages

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition

Declare @CNFFeatureID int
Declare @CNFLookupID int
Declare @NYFlag tinyint

Set @CNFFeatureID = 5
Set @CNFLookupID = 1
Set @NYFlag = 0
End Test Variable Definition **/

Declare @cmd varchar(500)
Declare @WhereClause varchar(50)

BEGIN
SET NOCOUNT ON
	If @NYFlag = 0
		Set @cmd = 'Select Distinct CNFFeatureID,CNFLookupID from CNF_LookupInfo Where CNFFeatureID = '+ltrim(@CNFFeatureID)+' Order By CNFLookupID'
	Else If @NYFlag = 1
		Set @cmd = 'Select Distinct CNFNYFeatureID as CNFFeatureID,CNFLookupID from CNF_LookupInfo Where CNFNYFeatureID = '+ltrim(@CNFFeatureID)+' Order By CNFLookupID'

	Exec (@cmd)

END



GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

