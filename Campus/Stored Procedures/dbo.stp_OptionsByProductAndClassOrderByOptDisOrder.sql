SET QUOTED_IDENTIFIER OFF SET ANSI_NULLS  ON 
GO
IF EXISTS (SELECT  * FROM sysobjects 
		WHERE ID = object_id(N'[dbo].[stp_OptionsByProductAndClassOrderByOptDisOrder]') 
		AND OBJECTPROPERTY(id, N'IsProcedure') = 1)
DROP PROCEDURE [dbo].[stp_OptionsByProductAndClassOrderByOptDisOrder]
go
/******************************************************************************************
PROCEDURE NAME:	stp_OptionsByProductAndClassOrderByOptDisOrder
AUTHOR:		Srikanth Mannam
DATE CREATED:	06/12/2002
DESCRIPTION:	
MODIFICATION HISTORY:
DATE		MODIFIED BY	MODIFICATION
----------  	-----------   	------------------------------------------------------------
********************************************************************************************/
CREATE PROCEDURE [dbo].[stp_OptionsByProductAndClassOrderByOptDisOrder]

(
	@intClassID	INT,
	@intEmployerID	INT,
	@intProductsID	INT
)
WITH ENCRYPTION
AS

SELECT ClassesOptions.* 
FROM ClassesOptions, Options  
WHERE classesOptions.OptionsID = Options.OptionsID
AND ClassesOptions.EmployersID = options.EmployersID 
AND ClassesOptions.ProductsID = options.ProductsID 
AND ClassesOptions.EmployersID = @intEmployerID
AND ClassesOptions.eeClassID =  @intClassID
AND ClassesOptions.ProductsID = @intProductsID
ORDER BY options.OptionDisplayOrder

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
GRANT  EXECUTE  ON [dbo].[stp_OptionsByProductAndClassOrderByOptDisOrder]  TO [eeCampus]
GO
