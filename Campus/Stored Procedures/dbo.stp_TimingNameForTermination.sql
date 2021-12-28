SET QUOTED_IDENTIFIER OFF SET ANSI_NULLS  ON 
GO
IF EXISTS (SELECT  * FROM sysobjects 
		WHERE ID = object_id(N'[dbo].[stp_TimingNameForTermination]') 
		AND OBJECTPROPERTY(id, N'IsProcedure') = 1)
DROP PROCEDURE [dbo].[stp_TimingNameForTermination]
GO
CREATE PROCEDURE [dbo].[stp_TimingNameForTermination]
(
	@intProductsID INT
)
/******************************************************************************************
PROCEDURE NAME:	stp_TimingNameForTermination
AUTHOR:		Srikanth Mannam
DATE CREATED:	06/12/2002
DESCRIPTION:	
MODIFICATION HISTORY:
DATE		MODIFIED BY	MODIFICATION
----------  	-----------   	------------------------------------------------------------

********************************************************************************************/
WITH ENCRYPTION
AS
SELECT eeT.eeTimingsName 
FROM 	eeTimings eeT, 
	EventsProductsConfig EPC, 
	eeWaitingRules eeWR 
--WHERE EPC.eewaitingRulesID = eeWR.eewaitingRulesID
WHERE eeT.eeTimingsID = eeWR.eeTimingsID
AND EPC.eeEventsID = 36 
AND EPC.ProductsID = @intProductsID

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
GRANT  EXECUTE  ON [dbo].[stp_TimingNameForTermination]  TO [eeCampus]
GO