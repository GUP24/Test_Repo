if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[stp_S_PIMapBenefit]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_PIMapBenefit]
GO

SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO



CREATE PROCEDURE dbo.stp_S_PIMapBenefit
@intProductsID int,
@intEventsID int

AS

/********************************************************************************
FOR:		stp_S_PIMapBenefit
CAMPUS VERSION: [7.33727]
DATE CREATED:	[3/23/2006]
AUTHOR: 	[Subhash Darisipudi]

MODIFICATION HISTORY:
DATE       MODIFIED BY         DESCRIPTION
________________________________________________________________________________
[Date]	   [Your Name]         [Description of Change]

********************************************************************************/

SET NOCOUNT ON

SELECT 	ltrim(rtrim(PI_Third_Party_Value)) AS BenefitName
FROM	Exg_Column_Map
WHERE	EE_Column_ID = CASE When @intEventsID in (2,31) Then 7 Else 4 End
	AND PI_Campus_Value = @intProductsID 




GO
SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

