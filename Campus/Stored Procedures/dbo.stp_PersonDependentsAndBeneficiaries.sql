SET QUOTED_IDENTIFIER OFF SET ANSI_NULLS  ON 
GO
IF EXISTS (SELECT  * FROM sysobjects 
		WHERE ID = object_id(N'[dbo].[stp_PersonDependentsAndBeneficiaries]') 
			AND OBJECTPROPERTY(id, N'IsProcedure') = 1)
	DROP PROCEDURE [dbo].[stp_PersonDependentsAndBeneficiaries]
GO
/******************************************************************************************
PROCEDURE NAME:	stp_PersonDependentsAndBeneficiaries
AUTHOR:		Srikanth Mannam
DATE CREATED:	06/12/2002
DESCRIPTION:	
MODIFICATION HISTORY:
DATE		MODIFIED BY	MODIFICATION
----------  	-----------   	------------------------------------------------------------
********************************************************************************************/
CREATE PROCEDURE [dbo].[stp_PersonDependentsAndBeneficiaries]
(
	@intPersonID	INT
)
WITH ENCRYPTION
AS
SELECT * 
FROM 	Dependents D,
	eeDependentRelation R 
WHERE d.eeDependentRelationID = R.eeDependentRelationID 
AND PersonsID = @intPersonID
AND D.isBeneficiary <> 4

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
GRANT  EXECUTE  ON [dbo].[stp_PersonDependentsAndBeneficiaries]  TO [eeCampus]
GO