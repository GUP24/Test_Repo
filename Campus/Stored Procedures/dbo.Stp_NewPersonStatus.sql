SET QUOTED_IDENTIFIER OFF SET ANSI_NULLS  ON 
GO
IF EXISTS (SELECT  * FROM sysobjects 
		WHERE ID = object_id(N'[dbo].[Stp_NewPersonStatus]') 
			AND OBJECTPROPERTY(id, N'IsProcedure') = 1)
	DROP PROCEDURE [dbo].[Stp_NewPersonStatus]
GO
/**************************************************************************************************************
PROCEDURE NAME:	stp_NewPersonStatus
AUTHOR:		Tamara
DATE CREATED:	02/07/2002
DESCRIPTION:	
MODIFICATION HISTORY:
DATE		MODIFIED BY	MODIFICATION
----------  	-----------   	-------------------------------------------------------------------------------
--		Tamara		'ListTableName' and 'Required'  were deleted from SELECT and Into statements
06/05/02	Subhash		Procedure Encrypted
06/14/2002	Subhash		Modified for DynamicColumns 'ForInsertableFlag' for ForManagerInsertable
06/25/2002	Subhash		Added new parameter for UserTypeFlag for the selection based on Type of Admin
07/01/2002	Srikanth	Removed Temp Table and modified qurey accordingly
***************************************************************************************************************/
CREATE PROCEDURE [dbo].[Stp_NewPersonStatus]
(
	@EmployersID 	INT, 
	@UserTypeFlag 	INT, 
	@TableID 	INT
)
WITH ENCRYPTION
AS
SET NOCOUNT ON

/*
For UserTypeFlag: 1 - SuperAdmin
		  2 - Admin
		  3 - ReadonlyAdmin
		  4 - Agent  
*/

SELECT 	DC.Caption CaptionName, 
	'' CaptionValue, 
	eDC.IDProperty IDPropertyName,
	eDC.NameProperty NamePropertyName, 
	eDC.ListTableName ListTableName,
	eDC.eeFieldTypeID FieldType,
	DC.ValidatedByASP RequiredFlag,
	DC.ForInsertableFlag EditFlag,
	eDC.HaveList ListFlag, 
	@EmployersID EmployersID,
	eDC.MaximumLength MaximumLength 
FROM DynamicColumns DC
INNER JOIN eeDynamicColumns eDC ON DC.eeDynamicColumnsID = eDC.eeDynamicColumnsID
WHERE DC.EmployersID = @EmployersID 
AND DC.UserTypeFlag = @UserTypeFlag 
AND eDC.eeDynamicTablesID = @TableID
AND DC.ForInsertableFlag = 1
ORDER BY DC.ColumnOrder

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
GRANT  EXECUTE  ON [dbo].[Stp_NewPersonStatus]  TO [eeCampus]
GO